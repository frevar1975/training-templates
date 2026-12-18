[CmdletBinding()]
param([Parameter(Mandatory)][string]$Tenant,[ValidateSet('Group','Members','Verify','Negative','Cleanup')][string]$Mode='Verify',[switch]$Apply,[string]$RunFile)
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

$groupName='AB650-L3-Regional-Operations-New-Hires'
$groupAlias='ab650-l3-newhires'
$groupDescription='AB650 Lab 3 - Onboarding reproducible'
$rows=@(Get-LabRows)
function Get-DemoGroup {
    $f=[Uri]::EscapeDataString("displayName eq '$groupName'")
    $r=Invoke-MgGraphRequest -Method GET -Uri ('https://graph.microsoft.com/v1.0/groups?$filter={0}&$select=id,displayName,description,mailNickname,securityEnabled,mailEnabled,groupTypes,assignedLicenses,isAssignableToRole' -f $f) -ErrorAction Stop
    $gs=@($r.value | Where-Object { $_ })
    if ($gs.Count -gt 1) { throw 'Grupo ambiguo.' }
    if ($gs.Count -eq 1) {
        $g=$gs[0]
        if ($g.description -ne $groupDescription -or $g.mailNickname -ne $groupAlias -or $g.securityEnabled -ne $true -or $g.mailEnabled -ne $false -or $g.isAssignableToRole -eq $true -or @($g.assignedLicenses | Where-Object { $_ }).Count -or @($g.groupTypes | Where-Object { $_ }).Count) { throw 'Grupo incompatible o fuera del escenario.' }
        $g
    }
}
function Get-Originals {
    foreach ($row in $rows) {
        $u=Get-LabUser $row.Upn
        if (!$u) { throw "Falta el usuario: $($row.Upn). Ejecute demo 03.1." }
        Assert-LabUser $u $row
        $u
    }
}
function Remove-Temporary($run) {
    if ($run.Tenant -ne $Tenant -or $run.Upn -notmatch ('^ab650-l3-test-[a-f0-9]{8}@'+[regex]::Escape($Tenant)+'$') -or !$run.Id) { throw 'Registro de prueba no valido.' }
    Connect-LabGraph @('User.ReadWrite.All')
    $u=Get-LabUser $run.Upn
    if (!$u) { Write-Host '[INFO] Usuario temporal no encontrado en usuarios activos.'; return }
    $originals=@(Get-Originals)
    if ($u.id -ne $run.Id -or $u.department -ne 'AB650 Lab 3 Negative Test' -or $u.displayName -ne 'AB650 Usuario de Prueba' -or $u.accountEnabled -ne $false -or @($u.assignedLicenses | Where-Object { $_ }).Count -or $u.id -in $originals.id) { throw 'Identidad temporal fuera del escenario.' }
    Write-Host ("Objetivo exclusivo: {0}" -f $run.Upn)
    if (!$Apply -or (Read-Host 'Escriba ELIMINAR para retirar SOLO el usuario temporal') -cne 'ELIMINAR') { return }
    Invoke-MgGraphRequest -Method DELETE -Uri ('https://graph.microsoft.com/v1.0/users/{0}' -f $u.id) -ErrorAction Stop | Out-Null
    Write-Host '[OK] Solicitud de eliminacion recuperable completada.'
    foreach ($row in $rows) { $now=Get-LabUser $row.Upn; Assert-LabUser $now $row; [pscustomobject]@{User=$row.Name;Conserved=($now.id -in $originals.id)} }
}
if ($Mode -eq 'Cleanup') {
    if (!$RunFile -or !(Test-Path -LiteralPath $RunFile -PathType Leaf)) { throw 'Indique el JSON local generado por Negative.' }
    Remove-Temporary (Get-Content -LiteralPath $RunFile -Raw | ConvertFrom-Json)
    return
}
if ($Mode -eq 'Negative') {
    Connect-LabGraph @('User.Read.All')
    $originals=@(Get-Originals)
    $duplicate=$rows[0]
    $alias='ab650-l3-test-'+[guid]::NewGuid().ToString('N').Substring(0,8)
    $upn="$alias@$Tenant"
    if (Get-LabUser $upn) { throw 'Colision de alias temporal, reintente.' }
    if (!$Apply -or (Read-Host 'Escriba PROBAR para enviar dos solicitudes de creacion') -cne 'PROBAR') { return }
    Connect-LabGraph @('User.Create')
    $batch=@(@{Name='AB650 Usuario Duplicado';Alias=$duplicate.Alias;Upn=$duplicate.Upn},@{Name='AB650 Usuario de Prueba';Alias=$alias;Upn=$upn})
    $run=$null
    foreach ($row in $batch) {
        try {
            $body=@{accountEnabled=$false;displayName=$row.Name;mailNickname=$row.Alias;userPrincipalName=$row.Upn;department='AB650 Lab 3 Negative Test';passwordProfile=@{password=(New-LabPassword);forceChangePasswordNextSignIn=$true}}
            $u=Invoke-MgGraphRequest -Method POST -Uri 'https://graph.microsoft.com/v1.0/users' -Body ($body | ConvertTo-Json -Depth 5) -ContentType 'application/json' -ErrorAction Stop
            if (!$u.id) { throw 'Sin identificador.' }
            if ($row.Upn -eq $upn) {
                $run=[pscustomobject]@{Tenant=$Tenant;Upn=$upn;Id=$u.id}
                $dir=Join-Path $env:LOCALAPPDATA 'AB650/Lab03/Negative'
                New-Item -ItemType Directory -Path $dir -Force | Out-Null
                $file=Join-Path $dir "$alias.json"
                $run | ConvertTo-Json | Set-Content -LiteralPath $file -Encoding UTF8
                Write-Host "Registro local: $file"
            }
            [pscustomobject]@{User=$row.Upn;Status='Created';Id=$u.id}
        } catch { [pscustomobject]@{User=$row.Upn;Status='Failed';Id=$null} }
        finally { Remove-Variable body -ErrorAction SilentlyContinue }
    }
    if ($run) { Remove-Temporary $run }
    else { Write-Warning 'No se confirmo el usuario nuevo. Compruebe por UPN antes de repetir.' }
    return
}
Connect-LabGraph @('User.Read.All','Group.ReadWrite.All','GroupMember.ReadWrite.All')
$g=Get-DemoGroup
if ($Mode -eq 'Group') {
    if (!$g -and $Apply -and (Read-Host 'Escriba CREAR para el grupo dedicado') -ceq 'CREAR') {
        $body=@{displayName=$groupName;description=$groupDescription;mailNickname=$groupAlias;securityEnabled=$true;mailEnabled=$false;groupTypes=@()}
        Invoke-MgGraphRequest -Method POST -Uri 'https://graph.microsoft.com/v1.0/groups' -Body ($body | ConvertTo-Json -Depth 4) -ContentType 'application/json' -ErrorAction Stop | Out-Null
        $g=Get-DemoGroup
    }
    if (!$g) { Write-Host 'Grupo no encontrado. Si se acaba de crear, espere la replicacion.'; return }
    [pscustomobject]@{Name=$g.displayName;Id=$g.id;Security=$g.securityEnabled;Mail=$g.mailEnabled}
    return
}
if (!$g) { throw 'Ejecute primero -Mode Group -Apply.' }
$originals=@(Get-Originals)
$members=@(Get-LabMembers $g.id)
if (@($members | Where-Object { $_.id -notin $originals.id }).Count) { throw 'El grupo contiene miembros ajenos al escenario; no se modifica.' }
if ($Mode -eq 'Members' -and $Apply -and (Read-Host 'Escriba AGREGAR para incorporar las cuentas de prueba faltantes') -ceq 'AGREGAR') {
    foreach ($u in $originals) {
        if ($u.id -notin $members.id) {
            $body=@{'@odata.id'=('https://graph.microsoft.com/v1.0/directoryObjects/{0}' -f $u.id)}
            Invoke-MgGraphRequest -Method POST -Uri ('https://graph.microsoft.com/v1.0/groups/{0}/members/$ref' -f $g.id) -Body ($body | ConvertTo-Json) -ContentType 'application/json' -ErrorAction Stop | Out-Null
        }
    }
    $members=@(Get-LabMembers $g.id)
}
foreach ($u in $originals) { [pscustomobject]@{User=$u.displayName;Member=($u.id -in $members.id)} }
