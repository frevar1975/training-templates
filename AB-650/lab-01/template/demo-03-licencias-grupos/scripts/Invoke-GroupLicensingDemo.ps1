#Requires -Version 5.1
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='High')]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')]
    [string]$TenantDomain,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Setup','Inspect','Prepare','Detect','Remediate','Validate','Reset','ResetCheck')]
    [string]$Stage,
    [ValidatePattern('^[A-Z]{2}$')]
    [string]$UsageLocation = 'US'
)
$ErrorActionPreference = 'Stop'
$marker = 'AB650 Lab 1 - Licenciamiento reproducible'
$parentName = 'AB650-Lic-Demo-Parent'
$childName = 'AB650-Lic-Demo-Child'
$directAlias = 'ab650-lic-direct'
$nestedAlias = 'ab650-lic-nested'

Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
Import-Module Microsoft.Graph.Users -ErrorAction Stop
Import-Module Microsoft.Graph.Groups -ErrorAction Stop
Import-Module Microsoft.Graph.Identity.DirectoryManagement -ErrorAction Stop

$scopes = @('Organization.Read.All','User.Read.All','Group.Read.All')
if ($Stage -eq 'Setup') {
    $scopes = @('Organization.Read.All','User.ReadWrite.All','Group.ReadWrite.All')
} elseif ($Stage -in @('Prepare','Remediate','Reset')) {
    $scopes += 'LicenseAssignment.ReadWrite.All'
}
Connect-MgGraph -TenantId $TenantDomain -Scopes $scopes -ContextScope Process -NoWelcome -ErrorAction Stop
$context = Get-MgContext
$org = @(Get-MgOrganization -Property Id,VerifiedDomains -ErrorAction Stop)
if (!$context -or $context.AuthType -ne 'Delegated' -or $org.Count -ne 1 -or
    $org[0].Id -ne $context.TenantId -or $TenantDomain -notin @($org[0].VerifiedDomains.Name)) {
    throw 'La organizacion consultada no coincide con el dominio indicado.'
}
$sku = @(Get-MgSubscribedSku -All -ErrorAction Stop | Where-Object {$_.SkuPartNumber -eq 'DEVELOPERPACK_E5'})
if ($sku.Count -ne 1 -or !$sku[0].SkuId) { throw 'No se encontro un SKU E5 Developer unico.' }
$e5 = $sku[0]
$available = $e5.PrepaidUnits.Enabled - $e5.ConsumedUnits

function Get-DemoUser([string]$Alias,[string]$Name) {
    $upn = "$Alias@$TenantDomain"
    $found = @(Get-MgUser -Filter "userPrincipalName eq '$upn'" -Property Id,DisplayName,UserPrincipalName,AccountEnabled,UsageLocation,UserType,AssignedLicenses,LicenseAssignmentStates -ErrorAction Stop)
    if ($found.Count -gt 1) { throw "Identidad ambigua: $upn" }
    if (!$found.Count) { return }
    $u = $found[0]
    if (!$u.Id -or $u.UserPrincipalName -ne $upn -or $u.DisplayName -ne $Name -or
        $u.AccountEnabled -ne $false -or $u.UserType -ne 'Member' -or $u.UsageLocation -ne $UsageLocation) {
        throw "Identidad no coincide con el escenario ficticio bloqueado: $upn"
    }
    if (@($u.AssignedLicenses | Where-Object {$_.SkuId -ne $e5.SkuId}).Count) {
        throw "La identidad contiene licencias ajenas al escenario: $upn"
    }
    return $u
}

function Get-DemoGroup([string]$Name) {
    $found = @(Get-MgGroup -Filter "displayName eq '$Name'" -All -Property Id,DisplayName,Description,SecurityEnabled,MailEnabled,GroupTypes,IsAssignableToRole,AssignedLicenses,LicenseProcessingState -ErrorAction Stop)
    if ($found.Count -gt 1) { throw "Grupo ambiguo: $Name" }
    if (!$found.Count) { return }
    $g = $found[0]
    if (!$g.Id -or $g.DisplayName -ne $Name -or $g.Description -ne $marker -or
        $g.SecurityEnabled -ne $true -or $g.MailEnabled -ne $false -or
        $g.IsAssignableToRole -eq $true -or @($g.GroupTypes | Where-Object {$_}).Count -gt 0) {
        throw "Grupo no corresponde a un grupo de seguridad dedicado y estatico: $Name"
    }
    if (@($g.AssignedLicenses | Where-Object {$_.SkuId -ne $e5.SkuId}).Count) {
        throw "El grupo contiene licencias ajenas al escenario: $Name"
    }
    return $g
}

function Get-Resources {
    @{
        Direct = (Get-DemoUser $directAlias 'AB650 Lic Direct')
        Nested = (Get-DemoUser $nestedAlias 'AB650 Lic Nested')
        Parent = (Get-DemoGroup $parentName)
        Child = (Get-DemoGroup $childName)
    }
}
function Get-MemberIds($Group) {
    if ($Group) {
        Get-MgGroupMember -GroupId $Group.Id -All -ErrorAction Stop | ForEach-Object {$_.Id}
    }
}
function Assert-Scope($R,[switch]$AllowMissing) {
    $pIds = @(Get-MemberIds $R.Parent)
    $cIds = @(Get-MemberIds $R.Child)
    $pAllowed = @($R.Direct.Id,$R.Child.Id) | Where-Object {$_}
    $cAllowed = @($R.Nested.Id) | Where-Object {$_}
    if (@($pIds | Where-Object {$_ -notin $pAllowed}).Count -or
        @($cIds | Where-Object {$_ -notin $cAllowed}).Count) {
        throw 'Se detectaron miembros ajenos al escenario. No se realizaran cambios.'
    }
    if (!$AllowMissing) {
        if (!$R.Parent -or !$R.Child -or !$R.Direct -or !$R.Nested) { throw 'Faltan recursos. Ejecuta Setup.' }
        if ($pIds.Count -ne 2 -or $R.Direct.Id -notin $pIds -or $R.Child.Id -notin $pIds -or
            $cIds.Count -ne 1 -or $R.Nested.Id -notin $cIds) {
            throw 'La membresia no coincide. Ejecuta Setup solo si el escenario esta sin licencias.'
        }
    }
    foreach ($u in @(@($R.Direct,$R.Nested) | Where-Object {$_})) {
        $allowedGroup = if ($u.Id -eq $R.Direct.Id) {$R.Parent.Id} else {$R.Child.Id}
        $states = @($u.LicenseAssignmentStates | Where-Object {$_.SkuId -eq $e5.SkuId})
        if (@($states | Where-Object {!$_.AssignedByGroup -or $_.AssignedByGroup -ne $allowedGroup}).Count) {
            throw 'Se detecto una asignacion E5 ajena a los grupos autorizados. Investiga manualmente.'
        }
        if ($u.AssignedLicenses.Count -and !$states.Count) { throw 'No se pudo confirmar el origen de la licencia del usuario.' }
    }
}
function Test-Pending($Group) {
    return ($Group -and $Group.LicenseProcessingState.State -in @('QueuedForProcessing','ProcessingInProgress'))
}
function Assert-Unlicensed($R) {
    foreach ($g in @(@($R.Parent,$R.Child) | Where-Object {$_})) {
        if ($g.AssignedLicenses.Count -or (Test-Pending $g)) { throw 'Hay licencias de grupo o procesamiento pendiente. Usa Reset y ResetCheck.' }
    }
    foreach ($u in @(@($R.Direct,$R.Nested) | Where-Object {$_})) {
        if ($u.AssignedLicenses.Count -or $u.LicenseAssignmentStates.Count) { throw 'Hay asignaciones de usuarios aun presentes. Espera y usa ResetCheck.' }
    }
}
function New-TestUser([string]$Alias,[string]$Name) {
    $body = @{
        DisplayName=$Name
        UserPrincipalName="$Alias@$TenantDomain"
        MailNickname=$Alias
        AccountEnabled=$false
        UsageLocation=$UsageLocation
        PasswordProfile=@{Password=([Guid]::NewGuid().ToString('N')+'!aA9'); ForceChangePasswordNextSignIn=$true}
    }
    try {
        $u = New-MgUser -BodyParameter $body -ErrorAction Stop -Confirm:$false
        if (!$u.Id) {throw 'No se confirmo la creacion de usuario.'}
        Write-Host "[OK] Usuario de prueba creado: $Alias"
    } finally { Remove-Variable body -ErrorAction SilentlyContinue }
}
function New-TestGroup([string]$Name) {
    $g = New-MgGroup -DisplayName $Name -Description $marker -MailNickname $Name -MailEnabled:$false -SecurityEnabled:$true -ErrorAction Stop -Confirm:$false
    if (!$g.Id) {throw 'No se confirmo la creacion de grupo.'}
    Write-Host "[OK] Grupo de prueba creado: $Name"
}
function Add-Link($Group,$ObjectId) {
    if ($ObjectId -notin @(Get-MemberIds $Group)) {
        New-MgGroupMemberByRef -GroupId $Group.Id -OdataId "https://graph.microsoft.com/v1.0/directoryObjects/$ObjectId" -ErrorAction Stop -Confirm:$false
        Write-Host "[SOLICITADO] Membresia de prueba: $($Group.DisplayName)"
    }
}
function Show-State($R) {
    @(foreach ($g in @(@($R.Parent,$R.Child) | Where-Object {$_})) {
        [PSCustomObject]@{Grupo=$g.DisplayName; E5=($g.AssignedLicenses.SkuId -contains $e5.SkuId); Procesamiento=$g.LicenseProcessingState.State; MiembrosDirectos=@(Get-MemberIds $g).Count}
    }) | Format-Table -AutoSize
    @(foreach ($u in @(@($R.Direct,$R.Nested) | Where-Object {$_})) {
        $a = @($u.LicenseAssignmentStates | Where-Object {$_.SkuId -eq $e5.SkuId})
        [PSCustomObject]@{
            Usuario=$u.DisplayName; E5=($u.AssignedLicenses.SkuId -contains $e5.SkuId)
            DesdeParent=($a.AssignedByGroup -contains $R.Parent.Id)
            DesdeChild=($a.AssignedByGroup -contains $R.Child.Id)
            Estado=($a.State -join ','); Error=($a.Error -join ',')
        }
    }) | Format-Table -AutoSize
    Get-MgSubscribedSku -All | Where-Object {$_.SkuPartNumber -eq 'DEVELOPERPACK_E5'} |
        Select-Object SkuPartNumber,@{N='Total';E={$_.PrepaidUnits.Enabled}},ConsumedUnits,@{N='Disponibles';E={$_.PrepaidUnits.Enabled-$_.ConsumedUnits}} | Format-Table -AutoSize
}
function Test-Active($User,$Group) {
    $a = @($User.LicenseAssignmentStates | Where-Object {$_.SkuId -eq $e5.SkuId})
    return (($User.AssignedLicenses.SkuId -contains $e5.SkuId) -and $a.Count -eq 1 -and
        $a[0].AssignedByGroup -eq $Group.Id -and $a[0].State -eq 'Active' -and
        (!$a[0].Error -or $a[0].Error -eq 'None'))
}
function Test-Fault($R) {
    return (($R.Parent.AssignedLicenses.SkuId -contains $e5.SkuId) -and
        !$R.Child.AssignedLicenses.Count -and (Test-Active $R.Direct $R.Parent) -and
        !$R.Nested.AssignedLicenses.Count -and !$R.Nested.LicenseAssignmentStates.Count)
}

$r = Get-Resources
if ($Stage -eq 'Inspect') {
    foreach ($key in @('Direct','Nested','Parent','Child')) {
        [PSCustomObject]@{Recurso=$key; Existe=($null -ne $r[$key])}
    }
    Assert-Scope $r -AllowMissing
    Show-State $r
    return
}
if ($Stage -eq 'Setup') {
    Assert-Scope $r -AllowMissing
    Assert-Unlicensed $r
    if ($available -lt 2) {throw 'Se requieren dos licencias disponibles para completar la demostracion.'}
    if (!$PSCmdlet.ShouldProcess($TenantDomain,'Crear o completar solamente los cuatro recursos ficticios y sus tres membresias')) {return}
    if (!$r.Direct) { New-TestUser $directAlias 'AB650 Lic Direct' }
    if (!$r.Nested) { New-TestUser $nestedAlias 'AB650 Lic Nested' }
    if (!$r.Parent) { New-TestGroup $parentName }
    if (!$r.Child) { New-TestGroup $childName }
    $r = Get-Resources
    if (!$r.Parent -or !$r.Child -or !$r.Direct -or !$r.Nested) {throw 'Alguna creacion todavia no es visible. Repite Inspect y Setup.'}
    Assert-Scope $r -AllowMissing
    Assert-Unlicensed $r
    Add-Link $r.Parent $r.Direct.Id
    Add-Link $r.Child $r.Nested.Id
    Add-Link $r.Parent $r.Child.Id
    Assert-Scope (Get-Resources)
    Write-Host '[OK] Estructura confirmada; no se asignaron licencias.' -ForegroundColor Green
    return
}

Assert-Scope $r
switch ($Stage) {
    'Prepare' {
        Assert-Unlicensed $r
        if ($available -lt 2) {throw 'Se requieren dos licencias disponibles para completar el ciclo.'}
        if ($PSCmdlet.ShouldProcess($r.Parent.DisplayName,'Asignar E5 al grupo Parent')) {
            Set-MgGroupLicense -GroupId $r.Parent.Id -AddLicenses @(@{SkuId=$e5.SkuId}) -RemoveLicenses @() -Confirm:$false -ErrorAction Stop | Out-Null
            Write-Host '[SOLICITADO] Asignacion Parent. Usa Detect para confirmar.'
        }
    }
    'Detect' {
        Show-State $r
        if (Test-Fault $r) { Write-Host '[OK] Fallo de herencia anidada reproducido: Direct tiene E5 y Nested no.' -ForegroundColor Green }
        else { Write-Host '[PENDIENTE/REVISAR] Aun no se confirma el escenario esperado. Comprueba estado y errores.' -ForegroundColor Yellow }
    }
    'Remediate' {
        if (!(Test-Fault $r)) {throw 'Detect debe confirmar el problema antes de remediar.'}
        if ($available -lt 1) {throw 'Se necesita una licencia E5 disponible.'}
        if ($PSCmdlet.ShouldProcess($r.Child.DisplayName,'Asignar E5 al grupo Child')) {
            Set-MgGroupLicense -GroupId $r.Child.Id -AddLicenses @(@{SkuId=$e5.SkuId}) -RemoveLicenses @() -Confirm:$false -ErrorAction Stop | Out-Null
            Write-Host '[SOLICITADO] Asignacion Child. Usa Validate para confirmar.'
        }
    }
    'Validate' {
        Show-State $r
        if (($r.Parent.AssignedLicenses.SkuId -contains $e5.SkuId) -and ($r.Child.AssignedLicenses.SkuId -contains $e5.SkuId) -and
            (Test-Active $r.Direct $r.Parent) -and (Test-Active $r.Nested $r.Child)) {
            Write-Host '[OK] Ambos usuarios activos mediante los grupos previstos.' -ForegroundColor Green
        } else { Write-Host '[PENDIENTE/REVISAR] No se confirma la remediacion. Comprueba estado y errores.' -ForegroundColor Yellow }
    }
    'Reset' {
        foreach ($g in @($r.Parent,$r.Child)) {
            if ($g.AssignedLicenses.SkuId -contains $e5.SkuId) {
                if ($PSCmdlet.ShouldProcess($g.DisplayName,'Retirar solo E5 del grupo de prueba')) {
                    Set-MgGroupLicense -GroupId $g.Id -AddLicenses @() -RemoveLicenses @($e5.SkuId) -Confirm:$false -ErrorAction Stop | Out-Null
                    Write-Host "[SOLICITADO] Retirada de E5: $($g.DisplayName)"
                }
            }
        }
        Write-Host 'Ejecuta ResetCheck hasta confirmar la liberacion.'
    }
    'ResetCheck' {
        Show-State $r
        if (!$r.Parent.AssignedLicenses.Count -and !$r.Child.AssignedLicenses.Count -and
            !$r.Direct.AssignedLicenses.Count -and !$r.Nested.AssignedLicenses.Count -and
            !$r.Direct.LicenseAssignmentStates.Count -and !$r.Nested.LicenseAssignmentStates.Count -and
            !(Test-Pending $r.Parent) -and !(Test-Pending $r.Child)) {
            Write-Host '[OK] Escenario sin E5, membresias intactas; listo para repetir.' -ForegroundColor Green
        } else {Write-Host '[PENDIENTE/REVISAR] Espera el procesamiento y consulta de nuevo.' -ForegroundColor Yellow}
    }
}
