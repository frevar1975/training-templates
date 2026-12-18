[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param(
    [Parameter(Mandatory)][ValidateSet('Prepare','Detect','Remediate','Validate')][string]$Stage,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9.-]+$')][string]$TenantDomain,
    [ValidatePattern('^[A-Za-z0-9._-]+$')][string]$DemoAlias='role-demo-example',
    [ValidateNotNullOrEmpty()][string]$UnitName='Role-Demo-Unit-Example',
    [switch]$Apply
)
$ErrorActionPreference='Stop'
$scopes=@('User.Read.All','AdministrativeUnit.Read.All','RoleManagement.Read.Directory','LicenseAssignment.Read.All')
if($Apply -and $Stage -in @('Prepare','Remediate')){$scopes+='RoleManagement.ReadWrite.Directory'}
Connect-MgGraph -TenantId $TenantDomain -Scopes $scopes -ContextScope Process -NoWelcome
$context=Get-MgContext
if(!$context){throw 'Sin conexion a Graph.'}
$upn="$DemoAlias@$TenantDomain"
if($upn -eq $context.Account){throw 'El principal de demo no puede ser la cuenta conectada.'}
$u=Get-MgUser -UserId $upn -Property Id,DisplayName,UserPrincipalName,AccountEnabled
if($u.UserPrincipalName -ne $upn -or $u.AccountEnabled -ne $false){throw 'Usa una cuenta de prueba dedicada y deshabilitada.'}
$safeName=$UnitName.Replace("'","''")
$units=@(Get-MgDirectoryAdministrativeUnit -Filter "displayName eq '$safeName'" -All)
if($units.Count -ne 1){throw 'La unidad dedicada debe existir y ser unica.'}
$unit=$units[0]
$defs=@(Get-MgRoleManagementDirectoryRoleDefinition -Filter "displayName eq 'Helpdesk Administrator'" -All)
if($defs.Count -ne 1 -or !$defs[0].IsBuiltIn){throw 'Definicion integrada Helpdesk Administrator no encontrada o ambigua.'}
$role=$defs[0]
$scope="/administrativeUnits/$($unit.Id)"
$assignments=@(Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '$($u.Id)'" -All)
$target=@($assignments | Where-Object {$_.RoleDefinitionId -eq $role.Id -and $_.DirectoryScopeId -eq $scope})
if($target.Count -gt 1){throw 'Asignacion de demo ambigua; revisa manualmente.'}
switch($Stage){
 'Prepare' {
   if(@(Get-MgDirectoryAdministrativeUnitMember -AdministrativeUnitId $unit.Id -All).Count){throw 'La unidad de prueba debe estar vacia.'}
   $plans=@(Get-MgUserLicenseDetail -UserId $u.Id -All | ForEach-Object {$_.ServicePlans} | Where-Object {$_.ServicePlanName -in @('AAD_PREMIUM','AAD_PREMIUM_P2') -and $_.ProvisioningStatus -eq 'Success'})
   if(!$plans.Count){throw 'Verifica licencia Entra P1/P2 y estado de provisionamiento.'}
   if($assignments.Count -ne $target.Count){throw 'Existen otras asignaciones directas. No se prepara el escenario.'}
   if($target.Count -eq 1){Write-Host '[OMITIDO] Escenario ya preparado.';break}
   if(!$Apply){Write-Host "[PLAN] Helpdesk Administrator -> $upn, solo $UnitName";break}
   if($PSCmdlet.ShouldProcess($upn,"Asignar Helpdesk Administrator solo en $UnitName")){
       New-MgRoleManagementDirectoryRoleAssignment -BodyParameter @{PrincipalId=$u.Id;RoleDefinitionId=$role.Id;DirectoryScopeId=$scope} | Out-Null
       Write-Host '[OK] Escenario preparado.'
   }
 }
 'Detect' {
   if($target.Count -eq 1){[PSCustomObject]@{Cuenta=$u.UserPrincipalName;Rol=$role.DisplayName;Alcance=$UnitName;Estado='Privilegio de prueba detectado'}}
   else{Write-Host '[SIN ASIGNACION] Ejecuta Prepare si necesitas iniciar la demostracion.'}
   if($assignments.Count -ne $target.Count){Write-Warning 'Hay otras asignaciones directas, no se modificaran.'}
 }
 'Remediate' {
   if(!$target.Count){Write-Host '[OMITIDO] Asignacion de demo ausente.';break}
   if(!$Apply){Write-Host "[PLAN] Retirar solo Helpdesk Administrator en $UnitName";break}
   if($PSCmdlet.ShouldProcess($upn,"Retirar exclusivamente Helpdesk Administrator de $UnitName")){
       Remove-MgRoleManagementDirectoryRoleAssignment -UnifiedRoleAssignmentId $target[0].Id -Confirm:$true
       Write-Host '[OK] Asignacion de demo retirada.'
   }
 }
 'Validate' {
   if(!$assignments.Count){Write-Host '[OK] Cuenta sin roles administrativos directos y con inicio bloqueado.'}
   elseif($target.Count){Write-Warning '[PENDIENTE] La asignacion de demostracion sigue presente.'}
   else{Write-Warning '[REVISAR] Asignacion de demostracion ausente; quedan otros roles directos.'}
 }
}
