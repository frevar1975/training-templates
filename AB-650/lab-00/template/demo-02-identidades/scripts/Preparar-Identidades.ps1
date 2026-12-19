[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9.-]+$')][string]$TenantDomain,
    [string]$ConfigPath = (Join-Path $PSScriptRoot '..\config.local.json'),
    [ValidateSet('Inventario','CrearUsuarios','AsignarLicencias','CrearGrupos','AsignarMiembros')][string]$Etapa='Inventario',
    [switch]$Apply
)
$ErrorActionPreference='Stop'
if (!(Test-Path -LiteralPath $ConfigPath -PathType Leaf)) { throw "Configuracion local no encontrada: $ConfigPath. Crea config.local.json desde config.example.json en la carpeta de Demo 00.2 y revisa sus valores." }
$config=Get-Content -LiteralPath $ConfigPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
if (!$config.users -or !$config.groups) { throw 'Config incompleta.' }
$aliases=@($config.users | ForEach-Object { $_.alias })
if (@($aliases | Select-Object -Unique).Count -ne $aliases.Count) { throw 'Alias de usuario duplicados.' }
foreach($u in $config.users){
    if($u.alias -notmatch '^[A-Za-z0-9._-]+$' -or $u.usageLocation -notmatch '^[A-Z]{2}$'){throw "Alias o ubicacion invalida: $($u.alias)"}
}
foreach($g in $config.groups){
    if (!$g.name -or $g.alias -notmatch '^[A-Za-z0-9._-]+$') { throw 'Grupo invalido.' }
    foreach($m in $g.members){if($m -notin $aliases){throw "Miembro no incluido en la lista autorizada: $m"}}
}
if (@($config.groups.name | Select-Object -Unique).Count -ne @($config.groups).Count){throw 'Nombre de grupo duplicado.'}
$scopes=@('User.Read.All','Organization.Read.All','Group.Read.All')
if ($Apply) {
    switch($Etapa){
        'CrearUsuarios' {$scopes += 'User.ReadWrite.All'}
        'AsignarLicencias' {$scopes += 'LicenseAssignment.ReadWrite.All'}
        'CrearGrupos' {$scopes += 'Group.ReadWrite.All'}
        'AsignarMiembros' {$scopes += 'GroupMember.ReadWrite.All'}
    }
}
Connect-MgGraph -TenantId $TenantDomain -Scopes $scopes -ContextScope Process -NoWelcome
if (!(Get-MgContext)) {throw 'No hay conexion Graph activa.'}
$allUsers=Get-MgUser -All -Property Id,DisplayName,UserPrincipalName,AccountEnabled,UsageLocation,AssignedLicenses,Department
if (!@($allUsers).Count) {throw 'Inventario vacio: comprueba conexion y permisos.'}
$sku=Get-MgSubscribedSku -All | Where-Object SkuPartNumber -eq $config.skuName
if (@($sku).Count -ne 1) {throw "SKU no encontrado o ambiguo: $($config.skuName)"}
function Find-User($alias){
    $upn="$alias@$TenantDomain"
    $found=@($allUsers | Where-Object UserPrincipalName -eq $upn)
    if ($found.Count -gt 1) {throw "UPN ambiguo: $upn"}
    if ($found.Count -eq 1) {return $found[0]}
}
function Find-Group($name){
    $safe=$name.Replace("'","''")
    $found=@(Get-MgGroup -Filter "displayName eq '$safe'" -Property Id,DisplayName,SecurityEnabled,MailEnabled,GroupTypes,IsAssignableToRole -All)
    if($found.Count -gt 1){throw "Nombre de grupo ambiguo: $name"}
    if($found.Count -eq 1){
        if(!$found[0].SecurityEnabled -or $found[0].MailEnabled -or $found[0].IsAssignableToRole -or $found[0].GroupTypes -contains 'DynamicMembership'){throw "Grupo no compatible con el escenario: $name"}
        return $found[0]
    }
}
switch($Etapa){
 'Inventario' {
    foreach($u in $config.users){
        $existing=Find-User $u.alias
        $sameName=@($allUsers | Where-Object DisplayName -eq $u.name)
        $status=if($existing){'Existe'}elseif($sameName.Count){'Revisar alias'}else{'No existe'}
        [PSCustomObject]@{Nombre=$u.name;UPN="$($u.alias)@$TenantDomain";Estado=$status;E5=if($existing){$existing.AssignedLicenses.SkuId -contains $sku.SkuId}else{$false}}
    }
    foreach($g in $config.groups){
        $existing=Find-Group $g.name
        if($existing){Write-Host "[EXISTE] $($g.name) / miembros: $(@(Get-MgGroupMember -GroupId $existing.Id -All).Count)"}
        else{Write-Host "[FALTA] $($g.name)"}
    }
 }
 'CrearUsuarios' {
    foreach($u in $config.users){
        $upn="$($u.alias)@$TenantDomain"
        if(Find-User $u.alias){Write-Host "[OMITIDO] Ya existe: $upn";continue}
        if(@($allUsers | Where-Object DisplayName -eq $u.name).Count){Write-Warning "Nombre existente con otro alias: $($u.name). Revisa la config.";continue}
        if(!$Apply){Write-Host "[PLAN] Crear $upn";continue}
        if(!$PSCmdlet.ShouldProcess($upn,'Crear usuario de prueba sin roles')){continue}
        $pw=Read-Host "Clave temporal para $upn" -AsSecureString
        $ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($pw)
        try{
            $plain=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
            $body=@{AccountEnabled=$true;DisplayName=$u.name;MailNickname=$u.alias;UserPrincipalName=$upn;UsageLocation=$u.usageLocation;PasswordProfile=@{Password=$plain;ForceChangePasswordNextSignIn=$true}}
            New-MgUser -BodyParameter $body | Out-Null
            Write-Host "[OK] Creado: $upn"
        }finally{
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
            Remove-Variable plain,pw,body -ErrorAction SilentlyContinue
        }
    }
 }
 'AsignarLicencias' {
    $pending=@()
    foreach($u in $config.users | Where-Object license){
        $existing=Find-User $u.alias
        if(!$existing -or !$existing.AccountEnabled -or !$existing.UsageLocation){throw "Revisa cuenta, habilitacion y ubicacion: $($u.alias)"}
        if($existing.AssignedLicenses.SkuId -notcontains $sku.SkuId){$pending+=$existing}
    }
    $free=$sku.PrepaidUnits.Enabled-$sku.ConsumedUnits
    Write-Host "SKU $($config.skuName): pendientes=$($pending.Count), disponibles=$free, total=$($sku.PrepaidUnits.Enabled), asignadas=$($sku.ConsumedUnits)"
    if($pending.Count -gt $free){
        $pending | Select-Object DisplayName,UserPrincipalName | Format-Table -AutoSize | Out-Host
        throw "Licencias insuficientes: se necesitan $($pending.Count), hay $free disponibles. Revisa config.local.json y la capacidad autorizada; no se ha aplicado ninguna asignacion en esta etapa."
    }
    foreach($u in $pending){
        if(!$Apply){Write-Host "[PLAN] Asignar SKU a $($u.UserPrincipalName)";continue}
        if($PSCmdlet.ShouldProcess($u.UserPrincipalName,"Asignar $($config.skuName)")){
            Set-MgUserLicense -UserId $u.Id -AddLicenses @(@{SkuId=$sku.SkuId}) -RemoveLicenses @() | Out-Null
            Write-Host "[OK] Licencia asignada: $($u.UserPrincipalName)"
        }
    }
 }
 'CrearGrupos' {
    foreach($g in $config.groups){
        if(Find-Group $g.name){Write-Host "[OMITIDO] Ya existe: $($g.name)";continue}
        if(!$Apply){Write-Host "[PLAN] Crear grupo $($g.name)";continue}
        if($PSCmdlet.ShouldProcess($g.name,'Crear grupo de seguridad ordinario')){
            New-MgGroup -DisplayName $g.name -MailNickname $g.alias -MailEnabled:$false -SecurityEnabled:$true -Description 'Grupo de prueba autorizado AB-650' | Out-Null
            Write-Host "[OK] Grupo creado: $($g.name)"
        }
    }
 }
 'AsignarMiembros' {
    foreach($g in $config.groups){
        $existing=Find-Group $g.name
        if(!$existing){throw "Grupo faltante: $($g.name)"}
        $current=@(Get-MgGroupMember -GroupId $existing.Id -All)
        foreach($alias in $g.members){
            $u=Find-User $alias
            if(!$u -or !$u.AccountEnabled){throw "Usuario faltante o deshabilitado: $alias"}
            if($current.Id -contains $u.Id){Write-Host "[OMITIDO] Ya es miembro: $alias";continue}
            if(!$Apply){Write-Host "[PLAN] $alias -> $($g.name)";continue}
            if($PSCmdlet.ShouldProcess($g.name,"Agregar miembro $alias")){
                New-MgGroupMemberByRef -GroupId $existing.Id -BodyParameter @{'@odata.id'="https://graph.microsoft.com/v1.0/directoryObjects/$($u.Id)"} | Out-Null
                Write-Host "[OK] $alias -> $($g.name)"
            }
        }
    }
 }
}
