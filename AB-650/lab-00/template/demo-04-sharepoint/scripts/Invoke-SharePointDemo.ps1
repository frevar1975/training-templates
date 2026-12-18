[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param(
 [Parameter(Mandatory)][ValidateSet('Bootstrap','Prepare','Detect','Remediate','Validate')][string]$Stage,
 [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9.-]+$')][string]$TenantDomain,
 [ValidatePattern('^[A-Za-z0-9._-]+$')][string]$RecipientAlias='demo-reader',
 [string]$OriginalFile,
 [string]$StatePath=(Join-Path $PSScriptRoot '..\state.local.json'),
 [switch]$Apply
)
$ErrorActionPreference='Stop'
$base='https://graph.microsoft.com/v1.0'
$scopes=@('Sites.Read.All','Files.Read.All','User.Read.All')
if($Apply -and $Stage -in @('Bootstrap','Prepare','Remediate')){$scopes+= 'Files.ReadWrite.All'}
Connect-MgGraph -TenantId $TenantDomain -Scopes $scopes -ContextScope Process -NoWelcome
$ctx=Get-MgContext
if(!$ctx){throw 'Sin conexion a Graph.'}
function Read-Graph($uri){Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop}
function Read-List($uri){
 $items=@()
 while($uri){
    $page=Read-Graph $uri
    if($null -eq $page.value){throw 'Respuesta de coleccion no valida.'}
    $items+=@($page.value)
    $uri=$page.'@odata.nextLink'
 }
 return $items
}
function New-Folder($uri,$name){
 $body=@{name=$name;folder=@{};'@microsoft.graph.conflictBehavior'='fail'} | ConvertTo-Json
 $item=Invoke-MgGraphRequest -Method POST -Uri $uri -Body $body -ContentType 'application/json' -ErrorAction Stop
 if(!$item.id -or $null -eq $item.folder){throw "Carpeta no confirmada: $name"}
 return $item
}
function Save-State($s){$s | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $StatePath -Encoding UTF8}
function Matches-Recipient($p,$u){
 if($p.link){return $false}
 if(@($p.roles).Count -ne 1 -or $p.roles[0] -ne 'read'){return $false}
 $v2=$p.grantedToV2
 return (
     ($v2.user.id -and $v2.user.id -eq $u.Id) -or
     ($v2.user.email -and $v2.user.email -eq $u.UserPrincipalName) -or
     ($v2.siteUser.email -and $v2.siteUser.email -eq $u.UserPrincipalName) -or
     ($v2.siteUser.loginName -and $v2.siteUser.loginName -like "*|$($u.UserPrincipalName)") -or
     ($p.invitation.email -and $p.invitation.email -eq $u.UserPrincipalName) -or
     ($p.grantedTo.user.id -and $p.grantedTo.user.id -eq $u.Id)
 )
}
$site=Read-Graph "$base/sites/root"
$drive=Read-Graph "$base/sites/$($site.id)/drive"
if(!$drive.id){throw 'Biblioteca predeterminada no confirmada.'}
Write-Host "Biblioteca: $($drive.name) / $($drive.webUrl)"
$parent=$null
foreach($name in @('A365Lab','documents','finance')){
 $children=if($parent){"$base/drives/$($drive.id)/items/$parent/children"}else{"$base/drives/$($drive.id)/root/children"}
 $match=@(Read-List $children | Where-Object name -eq $name)
 if($match.Count -gt 1){throw "Carpeta ambigua: $name"}
 if(!$match.Count){
    if($Stage -ne 'Bootstrap'){throw "Falta carpeta $name. Ejecuta Bootstrap."}
    if(!$Apply){Write-Host "[PLAN] Crear carpeta faltante: $name y continuar estructura";return}
    if(!$PSCmdlet.ShouldProcess($name,'Crear carpeta de laboratorio')){return}
    $folder=New-Folder $children $name
 }else{$folder=$match[0]}
 if(!$folder.id -or $null -eq $folder.folder){throw "Elemento no es carpeta: $name"}
 $parent=$folder.id
 Write-Host "[OK] Carpeta confirmada: $name"
}
$finance="$base/drives/$($drive.id)/items/$parent"
$original='Contoso_Finance_Policy.docx'
$demo='AB650-Permisos-Demo.txt'
function Ensure-File($filename,$path,$mime){
 $found=@(Read-List "$finance/children" | Where-Object name -eq $filename)
 if($found.Count -gt 1){throw "Archivo ambiguo: $filename"}
 if($found.Count){
    if($null -eq $found[0].file){throw "No es archivo: $filename"}
    Write-Host "[OMITIDO] Archivo existente: $filename"
    return $found[0]
 }
 if(!$Apply){Write-Host "[PLAN] Cargar $filename";return}
 if(!$path -or !(Test-Path -LiteralPath $path -PathType Leaf)){throw "No existe archivo local para $filename"}
 if((Get-Item -LiteralPath $path).Length -gt 250MB){throw 'Archivo demasiado grande para carga simple.'}
 if(!$PSCmdlet.ShouldProcess($filename,'Cargar archivo sin reemplazar')){return}
 $encoded=[Uri]::EscapeDataString($filename)
 $uri="$($finance):/$($encoded):/content?@microsoft.graph.conflictBehavior=fail"
 $item=Invoke-MgGraphRequest -Method PUT -Uri $uri -InputFilePath $path -ContentType $mime -ErrorAction Stop
 if(!$item.id){throw "Carga no confirmada: $filename"}
 Write-Host "[OK] Archivo confirmado: $filename"
 return $item
}
if($Stage -eq 'Bootstrap'){
 if($OriginalFile -and (Split-Path $OriginalFile -Leaf) -ne $original){throw 'El archivo original debe tener el nombre requerido por el lab.'}
 $null=Ensure-File $original $OriginalFile 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
 $temp=$null
 try{
     if($Apply){
       $temp=[IO.Path]::GetTempFileName()
       @('DOCUMENTO FICTICIO AB-650','Datos inventados para demostrar permisos directos.','No contiene informacion empresarial real.') | Set-Content -LiteralPath $temp -Encoding UTF8
     }
     $null=Ensure-File $demo $temp 'text/plain'
 }finally{if($temp -and (Test-Path -LiteralPath $temp)){Remove-Item -LiteralPath $temp -Force}}
 return
}
$items=@(Read-List "$finance/children" | Where-Object name -eq $demo)
if($items.Count -ne 1 -or !$items[0].id -or $null -eq $items[0].file){throw 'Archivo de prueba no confirmado. Ejecuta Bootstrap.'}
$item=$items[0]
$itemUrl="$base/drives/$($drive.id)/items/$($item.id)"
$permUrl="$itemUrl/permissions"
$recipient=Get-MgUser -UserId "$RecipientAlias@$TenantDomain" -Property Id,UserPrincipalName,AccountEnabled
if(!$recipient.AccountEnabled -or $recipient.UserPrincipalName -eq $ctx.Account){throw 'Selecciona otra cuenta ficticia interna habilitada, autorizada para el ejercicio.'}
$current=@(Read-List $permUrl)
$state=$null
if(Test-Path -LiteralPath $StatePath){
 $state=Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
 if($state.tenantId -ne $ctx.TenantId -or $state.driveId -ne $drive.id -or $state.itemId -ne $item.id -or $state.recipientId -ne $recipient.Id){throw 'Estado local de otro escenario. No se cambia ningun permiso.'}
}
switch($Stage){
 'Prepare'{
    if($state -and $state.status -ne 'Completed'){Write-Warning 'Ciclo anterior pendiente. Ejecuta Detect, Remediate y Validate; si el estado es Pending revisa manualmente.';return}
    if(!$Apply){Write-Host "[PLAN] Agregar lectura directa solo a $($recipient.UserPrincipalName) sobre $demo";return}
    if($current | Where-Object {Matches-Recipient $_ $recipient}) {throw 'Ya hay permiso de lectura directo visible para la cuenta; no se cambia.'}
    if(!$PSCmdlet.ShouldProcess($demo,"Conceder lectura individual a $($recipient.UserPrincipalName)")){return}
    $state=[PSCustomObject]@{tenantId=$ctx.TenantId;driveId=$drive.id;itemId=$item.id;recipientId=$recipient.Id;originalIds=@($current | ForEach-Object {$_.id});permissionId='';status='Pending'}
    Save-State $state
    $body=@{recipients=@(@{email=$recipient.UserPrincipalName});requireSignIn=$true;sendInvitation=$false;retainInheritedPermissions=$true;roles=@('read')} | ConvertTo-Json -Depth 6
    $result=Invoke-MgGraphRequest -Method POST -Uri "$itemUrl/invite" -Body $body -ContentType 'application/json' -ErrorAction Stop
    $fresh=@($result.value | Where-Object {$_.id -and $_.id -notin $state.originalIds -and (Matches-Recipient $_ $recipient)})
    if($fresh.Count -ne 1){throw 'No se confirmo un permiso individual nuevo. Estado Pending: revisa manualmente; no se eliminan otros permisos.'}
    $state.permissionId=$fresh[0].id
    $state.status='Active'
    Save-State $state
    Write-Host '[OK] Permiso de prueba registrado localmente.'
 }
 'Detect'{
    if(!$state -or $state.status -eq 'Pending' -or !$state.permissionId){throw 'No hay permiso de demo confirmado. Ejecuta Prepare o revisa el estado Pending.'}
    $p=@($current | Where-Object id -eq $state.permissionId)
    if($p.Count -eq 1 -and (Matches-Recipient $p[0] $recipient)){[PSCustomObject]@{Archivo=$demo;Usuario=$recipient.UserPrincipalName;Permiso='read';Estado='Detectado'}}
    elseif($p.Count){Write-Warning 'El permiso no coincide con el escenario; no retirar automaticamente.'}
    else{Write-Host '[SIN ASIGNACION] Permiso de demostracion ausente.'}
 }
 'Remediate'{
    if(!$state -or $state.status -eq 'Pending' -or !$state.permissionId){throw 'No hay permiso de demostracion confirmado.'}
    if($state.permissionId -in $state.originalIds){throw 'Proteccion: este permiso existia antes.'}
    $p=@($current | Where-Object id -eq $state.permissionId)
    if(!$p.Count){Write-Host '[OMITIDO] El permiso de demo ya no existe.';return}
    if($p.Count -ne 1 -or !(Matches-Recipient $p[0] $recipient)){throw 'Identidad o rol del permiso no coincide. No se elimina.'}
    if(!$Apply){Write-Host "[PLAN] Retirar solo permiso de lectura registrado para $($recipient.UserPrincipalName)";return}
    if($PSCmdlet.ShouldProcess($demo,'Retirar exclusivamente el permiso temporal registrado')){
        $permissionKey=[Uri]::EscapeDataString($state.permissionId)
        Invoke-MgGraphRequest -Method DELETE -Uri "$permUrl/$permissionKey" -ErrorAction Stop | Out-Null
        Write-Host 'Solicitud de retirada enviada. Ejecuta Validate.'
    }
 }
 'Validate'{
    if(!$state -or $state.status -eq 'Pending' -or !$state.permissionId){throw 'No hay ciclo confirmado para validar.'}
    $currentIds=@($current | ForEach-Object {$_.id})
    $missing=@($state.originalIds | Where-Object {$_ -notin $currentIds})
    if($state.permissionId -in $currentIds){Write-Warning 'Permiso de demostracion sigue presente.';return}
    if($missing.Count){Write-Warning 'Faltan permisos originales. No se realizan cambios automaticos; revisar.';return}
    $state.status='Completed';Save-State $state
    Write-Host '[OK] Permiso temporal ausente. Identificadores originales conservados. Ciclo listo para repetir.'
 }
}
