[CmdletBinding()]
param([Parameter(Mandatory)][string]$Tenant,[ValidateSet('Validate','Inventory','Create','Verify')][string]$Mode='Validate',[switch]$Apply)
$ErrorActionPreference = 'Stop'
if ($Tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]{0,62}\.onmicrosoft\.com$' -or $Tenant -in @('tu-tenant.onmicrosoft.com','yourtenant.onmicrosoft.com')) { throw 'Indique el dominio real de un tenant autorizado.' }
function Connect-LabGraph([string[]]$Scopes) {
    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    if (Get-MgContext) { Disconnect-MgGraph | Out-Null }
    Connect-MgGraph -TenantId $Tenant -Scopes $Scopes -ContextScope Process -NoWelcome -ErrorAction Stop
    $ctx = Get-MgContext
    if (!$ctx -or $ctx.AuthType -ne 'Delegated' -or $ctx.Account -notlike "*@$Tenant") { throw 'La cuenta administrativa debe pertenecer al dominio indicado.' }
    foreach ($s in $Scopes) { if ($ctx.Scopes -notcontains $s) { throw "Falta el permiso $s." } }
}
function Get-LabUser([string]$Upn) {
    $filter = [Uri]::EscapeDataString("userPrincipalName eq '$Upn'")
    $uri = 'https://graph.microsoft.com/v1.0/users?$filter={0}&$select=id,displayName,userPrincipalName,department,accountEnabled,assignedLicenses' -f $filter
    $r = Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop
    $items = @($r.value | Where-Object { $_ })
    if ($items.Count -gt 1) { throw 'Resultado ambiguo.' }
    if ($items.Count -eq 1) { $items[0] }
}
function New-LabPassword {
    $bytes = New-Object byte[] 24
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes); 'Aa1!' + [Convert]::ToBase64String($bytes) }
    finally { $rng.Dispose() }
}
function Get-LabRows {
    $rows = @(Import-Csv -LiteralPath (Join-Path $PSScriptRoot '../data/new-hires.csv'))
    $expected = @('ab650-l3-priya','ab650-l3-jamie','ab650-l3-alex','ab650-l3-dana','ab650-l3-sam')
    if ($rows.Count -ne $expected.Count -or (Compare-Object ($rows.MailNickname | Sort-Object) ($expected | Sort-Object))) { throw 'El CSV debe contener exactamente los cinco alias del escenario.' }
    foreach ($row in $rows) {
        if ($row.DisplayName -notlike 'AB650 *' -or [string]::IsNullOrWhiteSpace($row.DisplayName)) { throw 'Nombre de prueba invalido.' }
        [pscustomobject]@{ Name=$row.DisplayName; Alias=$row.MailNickname; Upn=("$($row.MailNickname)@$Tenant") }
    }
}
function Assert-LabUser($User,$Row) {
    if (!$User.id -or $User.department -ne 'AB650 Lab 3' -or $User.displayName -ne $Row.Name -or $User.userPrincipalName -ne $Row.Upn) { throw "Identidad fuera del escenario: $($Row.Upn)" }
}
function Get-LabMembers([string]$GroupId) {
    $uri = 'https://graph.microsoft.com/v1.0/groups/{0}/members?$select=id,displayName,userPrincipalName' -f $GroupId
    do {
        $r = Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop
        foreach ($m in $r.value) { $m }
        $uri = $r.'@odata.nextLink'
    } while ($uri)
}

$rows = @(Get-LabRows)
if ($Mode -eq 'Validate') { $rows | Format-Table Name,Upn; return }
Connect-LabGraph @('User.Read.All')
$inventory = @(foreach ($row in $rows) {
    $u = Get-LabUser $row.Upn
    if ($u) { Assert-LabUser $u $row }
    [pscustomobject]@{ Name=$row.Name; Alias=$row.Alias; Upn=$row.Upn; Id=$u.id; Exists=[bool]$u; Enabled=$u.accountEnabled; Licenses=@($u.assignedLicenses | Where-Object { $_ }).Count }
})
if ($Mode -in @('Inventory','Verify')) {
    $inventory | Format-Table Name,Upn,Exists,Enabled,Licenses,Id -AutoSize
    if ($Mode -eq 'Verify' -and @($inventory | Where-Object { !$_.Exists }).Count) { throw 'Faltan identidades.' }
    return
}
$inventory | Format-Table Name,Upn,Exists
if (!$Apply) { Write-Host 'Solo inventario. Agregue -Apply para crear las cuentas faltantes.'; return }
if ((Read-Host 'Escriba CREAR para las cuentas de prueba faltantes') -cne 'CREAR') { return }
Connect-LabGraph @('User.Create')
$records = @(foreach ($row in $inventory) {
    if ($row.Exists) { [pscustomobject]@{Upn=$row.Upn; Id=$row.Id; Status='Reused'}; continue }
    try {
        $body = @{ accountEnabled=$false; displayName=$row.Name; mailNickname=$row.Alias; userPrincipalName=$row.Upn; department='AB650 Lab 3'; passwordProfile=@{password=(New-LabPassword);forceChangePasswordNextSignIn=$true} }
        $u = Invoke-MgGraphRequest -Method POST -Uri 'https://graph.microsoft.com/v1.0/users' -Body ($body | ConvertTo-Json -Depth 5) -ContentType 'application/json' -ErrorAction Stop
        if (!$u.id) { throw 'No se recibio identificador.' }
        [pscustomobject]@{Upn=$row.Upn;Id=$u.id;Status='Created'}
    } catch {
        [pscustomobject]@{Upn=$row.Upn;Id=$null;Status='Failed: revisar inventario antes de reintentar'}
    } finally { Remove-Variable body -ErrorAction SilentlyContinue }
})
$records | Format-Table -AutoSize
Connect-LabGraph @('User.Read.All')
foreach ($r in $records) {
    if (!$r.Id) { continue }
    $u = Invoke-MgGraphRequest -Method GET -Uri ('https://graph.microsoft.com/v1.0/users/{0}?$select=id,displayName,userPrincipalName,accountEnabled,assignedLicenses,department' -f $r.Id) -ErrorAction Stop
    [pscustomobject]@{Name=$u.displayName;IdMatches=($u.id -eq $r.Id);UpnMatches=($u.userPrincipalName -eq $r.Upn);Enabled=$u.accountEnabled;Licenses=@($u.assignedLicenses | Where-Object { $_ }).Count}
}
