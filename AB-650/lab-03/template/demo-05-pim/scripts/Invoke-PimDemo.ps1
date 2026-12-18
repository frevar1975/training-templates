# AB650 Demo 03.5. Authorized, isolated training tenant only. Windows PowerShell 5.1.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]{0,62}\.onmicrosoft\.com$')][string]$Tenant,
 [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$')][string]$AdminAlias,
 [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$')][string]$RequesterAlias='JoniS',
 [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$')][string]$ApproverAlias='LynneR',
 [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$')][string]$SecondApproverAlias='PattiF',
 [ValidateSet('Prepare','Configure','Eligible','MfaCheck','CA','Activate','Approve','Verify','Deactivate','RemoveEligibility')][string]$Mode='Prepare',
 [string]$RunFile,[switch]$Apply
)
$ErrorActionPreference='Stop'
$g='https://graph.microsoft.com/v1.0'; $r="$g/roleManagement/directory"; $p="$g/policies/roleManagementPolicies"
$marker='AB650 Lab 3 - Demo PIM reproducible'
$ids=@('Expiration_EndUser_Assignment','Enablement_EndUser_Assignment','Approval_EndUser_Assignment')
if ($Tenant -in @('tu-tenant.onmicrosoft.com','yourtenant.onmicrosoft.com')) { throw 'Use the real lab domain.' }
if (@(@($AdminAlias,$RequesterAlias,$ApproverAlias,$SecondApproverAlias) | Sort-Object -Unique).Count -ne 4) { throw 'Use four different users.' }
if (!$RunFile) { $RunFile=Join-Path $env:LOCALAPPDATA "AB650\PIM\Demo03-5-$Tenant.json" }
function Get-G($uri) { Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop }
function List-G($uri) { do { $resp=Get-G $uri; $resp.value | Where-Object { $_ }; $uri=$resp.'@odata.nextLink' } while($uri) }
function Write-G($method,$uri,$body) { Invoke-MgGraphRequest -Method $method -Uri $uri -Body ($body|ConvertTo-Json -Depth 40) -ContentType 'application/json' -ErrorAction Stop }
function Filter-G($collection,$filter) { List-G "$r/${collection}?`$filter=$([Uri]::EscapeDataString($filter))" }
function Confirm-Demo($word) { if (!$Apply -or (Read-Host "Type $word to continue") -cne $word) { throw 'Cancelled. Changes require -Apply and confirmation.' } }
function Save-Demo { $state | ConvertTo-Json -Depth 40 | Out-File -LiteralPath $RunFile -Encoding utf8 }
function User-Demo($alias) {
 $u=Get-G "$g/users/${alias}@${Tenant}?`$select=id,displayName,userPrincipalName,accountEnabled,assignedPlans"
 if (!$u.id -or $u.userPrincipalName -ine "$alias@$Tenant" -or !$u.accountEnabled) { throw "Invalid or disabled user: $alias" }
 $u
}
function Role-Idle($roleId) {
 $f="roleDefinitionId eq '$roleId'"
 $a=@(Filter-G 'roleAssignmentScheduleInstances' $f); $e=@(Filter-G 'roleEligibilityScheduleInstances' $f)
 $q=@(foreach($c in @('roleAssignmentScheduleRequests','roleEligibilityScheduleRequests')) { Filter-G $c $f | Where-Object { $_.status -match '^Pending|^Provisioning$|^AdminApproved$' } })
 if ($a.Count -or $e.Count -or $q.Count) { throw 'Existing assignments or pending requests; stop, do not remove unrelated access.' }
}
function Pair($collection) { Filter-G $collection "principalId eq '$($state.JoniId)' and roleDefinitionId eq '$($state.RolId)'" }
function Rule-Body($rule) {
 $b=[ordered]@{'@odata.type'=$rule.'@odata.type'}
 switch($rule.id) {
 'Expiration_EndUser_Assignment' {$b.maximumDuration=$rule.maximumDuration;$b.isExpirationRequired=$rule.isExpirationRequired}
 'Enablement_EndUser_Assignment' {$b.enabledRules=@($rule.enabledRules|Sort-Object)}
 'Approval_EndUser_Assignment' {$b.setting=$rule.setting}
 default {throw 'Unknown rule'}
 }; $b
}
$state=$null; $actor="$AdminAlias@$Tenant"; $tid=$Tenant
if($Mode -ne 'Prepare') {
 if(!(Test-Path -LiteralPath $RunFile)){throw "Missing run file: $RunFile"}
 $state=Get-Content -LiteralPath $RunFile -Raw|ConvertFrom-Json
 if($state.Marker -ne $marker -or $state.Tenant -ine $Tenant){throw 'Wrong run file.'}
 $tid=$state.TenantId
}
$scopes=@('User.Read','RoleManagement.Read.Directory')
switch($Mode){
 'Prepare' {$scopes+=@('User.Read.All','LicenseAssignment.Read.All','RoleManagementPolicy.Read.Directory')}
 'Configure' {$scopes+='RoleManagementPolicy.ReadWrite.Directory'}
 'Eligible' {$scopes+='RoleEligibilitySchedule.ReadWrite.Directory'}
 'MfaCheck' {$scopes+='UserAuthenticationMethod.Read.All'}
 'CA' {$scopes+=@('Policy.Read.All','Policy.ReadWrite.ConditionalAccess')}
 'Activate' {$actor=$state.JoniUPN;$scopes=@('User.Read','RoleAssignmentSchedule.ReadWrite.Directory')}
 'Approve' {$actor=$state.ApproverUPN;$scopes=@('User.Read','RoleAssignmentSchedule.ReadWrite.Directory','PrivilegedAccess.ReadWrite.AzureAD')}
 'Deactivate' {$actor=$state.JoniUPN;$scopes=@('User.Read','RoleAssignmentSchedule.ReadWrite.Directory')}
 'RemoveEligibility' {$scopes+='RoleEligibilitySchedule.ReadWrite.Directory'}
}
if(Get-MgContext){Disconnect-MgGraph|Out-Null}
Connect-MgGraph -TenantId $tid -Scopes $scopes -LoginHint $actor -ContextScope Process -NoWelcome -ErrorAction Stop|Out-Null
$ctx=Get-MgContext; $me=Get-G "$g/me"
if($ctx.Account -ine $actor -or $me.userPrincipalName -ine $actor -or ($state -and $ctx.TenantId -ne $state.TenantId)){throw 'Wrong identity or tenant.'}
if($Mode -in @('Activate','Deactivate') -and $me.id -ne $state.JoniId){throw 'Wrong requester'}
if($Mode -eq 'Approve' -and ($me.id -notin $state.Aprobadores -or $me.id -eq $state.JoniId)){throw 'Wrong approver'}
switch($Mode){
 'Prepare' {
  if(Test-Path -LiteralPath $RunFile){throw 'Run already exists. Restore it or choose a new run file.'}
  $users=@((User-Demo $RequesterAlias),(User-Demo $ApproverAlias),(User-Demo $SecondApproverAlias))
  $p2=@(List-G "$g/subscribedSkus"|ForEach-Object {$_.servicePlans}|Where-Object servicePlanName -eq 'AAD_PREMIUM_P2'|ForEach-Object {$_.servicePlanId})
  foreach($u in $users){if(!($u.assignedPlans|Where-Object {$_.servicePlanId -in $p2 -and $_.capabilityStatus -eq 'Enabled'})){throw "Verify Entra P2: $($u.userPrincipalName)"}}
  $roles=@(Filter-G 'roleDefinitions' "displayName eq 'Message Center Reader'")
  if($roles.Count -ne 1){throw 'Role not unique'}; $role=$roles[0]; Role-Idle $role.id
  $f=[Uri]::EscapeDataString("principalId eq '$($users[0].id)'")
  $trans=Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/beta/roleManagement/directory/transitiveRoleAssignments?`$count=true&`$filter=$f" -Headers @{ConsistencyLevel='eventual'} -ErrorAction Stop
  if($trans.'@odata.count' -ne 0){throw 'Requester has administrative assignments; use a non-admin test user.'}
  $f=[Uri]::EscapeDataString("scopeId eq '/' and scopeType eq 'DirectoryRole' and roleDefinitionId eq '$($role.id)'")
  $pa=@(List-G "$g/policies/roleManagementPolicyAssignments?`$filter=$f")
  if($pa.Count -ne 1){throw 'Policy not unique'}
  $rules=@(List-G "$p/$($pa[0].policyId)/rules")
  $orig=@($rules|Where-Object {$_.id -in $ids})
  $ac=@($rules|Where-Object id -eq 'AuthenticationContext_EndUser_Assignment')
  if($orig.Count -ne 3 -or $ac.Count -ne 1 -or $ac[0].isEnabled -ne $false){throw 'Unexpected policy or authentication context; do not change it.'}
  if(($orig|Where-Object id -eq $ids[2]).setting.isApprovalRequired){throw 'Existing approval workflow. Use isolated tenant/role.'}
  $orig|ForEach-Object {[pscustomobject]@{Rule=$_.id;Original=(Rule-Body $_|ConvertTo-Json -Depth 20 -Compress)}}
  if(!$Apply){Write-Host 'Inspection complete. Use -Apply to save baseline.';break}
  Confirm-Demo 'PREPARAR'
  $folder=Split-Path $RunFile -Parent;New-Item -ItemType Directory -Force -Path $folder|Out-Null
  $backup=Join-Path $folder ("MessageCenterReader-"+[guid]::NewGuid()+'.json')
  [pscustomobject]@{Tenant=$Tenant;TenantId=$ctx.TenantId;RolId=$role.id;PoliticaId=$pa[0].policyId;Reglas=$rules}|ConvertTo-Json -Depth 40|Out-File -LiteralPath $backup -Encoding utf8 -NoClobber
  $state=[pscustomobject]@{Marker=$marker;Tenant=$Tenant;TenantId=$ctx.TenantId;RolId=$role.id;PoliticaId=$pa[0].policyId;JoniId=$users[0].id;JoniUPN=$users[0].userPrincipalName;ApproverUPN=$users[1].userPrincipalName;Aprobadores=@($users[1].id,$users[2].id);Backup=$backup;ElegibilidadId=$null;Activation=$null;CAPolicyId=$null}
  Save-Demo;Write-Host "Run: $RunFile"
 }
 'Configure' {
  Role-Idle $state.RolId; $backup=Get-Content $state.Backup -Raw|ConvertFrom-Json
  if($backup.TenantId -ne $state.TenantId -or $backup.PoliticaId -ne $state.PoliticaId){throw 'Wrong backup'}
  $original=@($backup.Reglas|Where-Object {$_.id -in $ids})
  foreach($id in $ids){$now=Get-G "$p/$($state.PoliticaId)/rules/$id";$old=$original|Where-Object id -eq $id;if((Rule-Body $now|ConvertTo-Json -Depth 40 -Compress) -ne (Rule-Body $old|ConvertTo-Json -Depth 40 -Compress)){throw "Rule already changed: $id. Review/restore before retry."}}
  Confirm-Demo 'CONFIGURAR'
  foreach($id in $ids){
   $rule=$original|Where-Object id -eq $id
   switch($id){
    'Expiration_EndUser_Assignment' {$rule.maximumDuration='PT4H';$rule.isExpirationRequired=$true}
    'Enablement_EndUser_Assignment' {$rule.enabledRules=@(@($rule.enabledRules)+@('MultiFactorAuthentication','Justification')|Sort-Object -Unique)}
    'Approval_EndUser_Assignment' {
     $rule.setting.isApprovalRequired=$true;$rule.setting.isRequestorJustificationRequired=$true;$rule.setting.approvalMode='SingleStage'
     $rule.setting.approvalStages=@(@{approvalStageTimeOutInDays=1;isApproverJustificationRequired=$true;escalationTimeInMinutes=0;isEscalationEnabled=$false;escalationApprovers=@();primaryApprovers=@($state.Aprobadores|ForEach-Object {@{'@odata.type'='#microsoft.graph.singleUser';userId=$_}})})
    }
   }
   Write-G PATCH "$p/$($state.PoliticaId)/rules/$id" (Rule-Body $rule)|Out-Null
   $v=Get-G "$p/$($state.PoliticaId)/rules/$id";[pscustomobject]@{Rule=$id;Readback=(Rule-Body $v|ConvertTo-Json -Depth 20 -Compress)}
  }
 }
 'Eligible' {
  Role-Idle $state.RolId
  if($state.ElegibilidadId){throw 'Eligibility already recorded'}
  $d=Get-G "$p/$($state.PoliticaId)/rules/$($ids[0])";$en=Get-G "$p/$($state.PoliticaId)/rules/$($ids[1])";$ap=Get-G "$p/$($state.PoliticaId)/rules/$($ids[2])"
  $actualApprovers=@($ap.setting.approvalStages|ForEach-Object {$_.primaryApprovers}|ForEach-Object {$_.userId}|Sort-Object)
  if($d.maximumDuration -ne 'PT4H' -or !$d.isExpirationRequired -or 'MultiFactorAuthentication' -notin $en.enabledRules -or 'Justification' -notin $en.enabledRules -or !$ap.setting.isApprovalRequired -or ($actualApprovers -join ',') -ne (@($state.Aprobadores|Sort-Object) -join ',')){throw 'Policy does not match demo'}
  Confirm-Demo 'ELEGIBILIDAD';$utc=[DateTime]::UtcNow
  $res=Write-G POST "$r/roleEligibilityScheduleRequests" @{action='adminAssign';justification=$marker;principalId=$state.JoniId;roleDefinitionId=$state.RolId;directoryScopeId='/';scheduleInfo=@{startDateTime=$utc.ToString('o');expiration=@{type='afterDateTime';endDateTime=$utc.AddHours(24).ToString('o')}}}
  if(!$res.targetScheduleId){throw 'No schedule ID. Verify live state before retrying.'}
  $state.ElegibilidadId=$res.targetScheduleId;Save-Demo
  [pscustomobject]@{Action=$res.action;Status=$res.status;ScheduleId=$res.targetScheduleId}
 }
 'MfaCheck' {
  $res=Get-G "$g/users/$($state.JoniId)/authentication/microsoftAuthenticatorMethods"
  [pscustomobject]@{Requester=$state.JoniUPN;AuthenticatorRegistered=(@($res.value|Where-Object {$_.id}).Count -gt 0)}
 }
 'CA' {
  $defaults=Get-G "$g/policies/identitySecurityDefaultsEnforcementPolicy"
  if($defaults.isEnabled -ne $false){throw 'Do not disable Security Defaults for this exercise'}
  $ca="$g/identity/conditionalAccess/policies";$name="AB650-L3-PIM-MFA-$RequesterAlias"
  if($state.CAPolicyId -or @(List-G $ca|Where-Object displayName -eq $name).Count){throw 'CA already exists; inspect, do not create duplicate.'}
  Write-Host "Requires MFA for all resources for $($state.JoniUPN) only. Confirm Authenticator is registered."
  Confirm-Demo 'CREAR-CA'
  $cp=Write-G POST $ca @{displayName=$name;state='enabledForReportingButNotEnforced';conditions=@{users=@{includeUsers=@($state.JoniId)};applications=@{includeApplications=@('All')};clientAppTypes=@('all')};grantControls=@{operator='OR';builtInControls=@('mfa')}}
  if(!$cp.id){throw 'No CA ID returned'}
  $state.CAPolicyId=$cp.id;Save-Demo
  $check=Get-G "$ca/$($cp.id)"
  if(@($check.conditions.users.includeUsers).Count -ne 1 -or $check.conditions.users.includeUsers[0] -ne $state.JoniId -or $check.conditions.users.includeGroups -or $check.conditions.users.includeRoles -or $check.conditions.users.includeGuestsOrExternalUsers){throw 'Unexpected CA scope'}
  Confirm-Demo 'ACTIVAR-CA'
  Write-G PATCH "$ca/$($cp.id)" @{state='enabled'}|Out-Null
  $check=Get-G "$ca/$($cp.id)"
  [pscustomobject]@{Policy=$check.displayName;State=$check.state;Requester=$state.JoniUPN}
  Write-Host 'Reconnect after propagation; if necessary revoke only the requester test sessions (see README).'
 }
 'Activate' {
  if(!$state.ElegibilidadId -or $state.Activation){throw 'Missing eligibility or activation already recorded. Check live state.'}
  Confirm-Demo 'SOLICITAR'
  $res=Write-G POST "$r/roleAssignmentScheduleRequests" @{action='selfActivate';principalId=$state.JoniId;roleDefinitionId=$state.RolId;directoryScopeId='/';justification=$marker;scheduleInfo=@{startDateTime=[DateTime]::UtcNow.ToString('o');expiration=@{type='afterDuration';duration='PT4H'}}}
  if(!$res.id){throw 'No activation ID; inspect before retrying.'}
  $state.Activation=$res;Save-Demo
  [pscustomobject]@{Action=$res.action;Status=$res.status;ApprovalId=$res.approvalId}
 }
 'Approve' {
  if(!$state.Activation.approvalId -or $state.Activation.principalId -ne $state.JoniId -or $state.Activation.roleDefinitionId -ne $state.RolId){throw 'Invalid activation state'}
  $uri="https://graph.microsoft.com/beta/roleManagement/directory/roleAssignmentApprovals/$($state.Activation.approvalId)"
  $approval=Get-G $uri
  $pending=@($approval.steps|Where-Object {$_.assignedToMe -eq $true -and $_.reviewResult -eq 'NotReviewed' -and $_.status -eq 'InProgress'})
  if($pending.Count -ne 1){throw 'No unique pending step. Wait for provisioning or inspect live state.'}
  Confirm-Demo 'APROBAR'
  Write-G PATCH "$uri/steps/$($pending[0].id)" @{reviewResult='Approve';justification='AB650 Lab 3 - Acceso temporal autorizado'}|Out-Null
  (Get-G $uri).steps|ForEach-Object {[pscustomobject]@{Status=$_.status;Result=$_.reviewResult;Reviewer=$_.reviewedBy.displayName}}
 }
 'Verify' {
  $a=@(Pair 'roleAssignmentScheduleInstances');$e=@(Pair 'roleEligibilityScheduleInstances')
  [pscustomobject]@{Requester=$state.JoniUPN;Role='Message Center Reader';Active=$a.Count;Eligible=$e.Count}
  foreach($i in $a){[pscustomobject]@{Type=$i.assignmentType;StartUTC=$i.startDateTime;EndUTC=$i.endDateTime;Hours=([DateTimeOffset]$i.endDateTime-[DateTimeOffset]$i.startDateTime).TotalHours}}
 }
 'Deactivate' {
  if(!$state.Activation -or $state.Activation.principalId -ne $state.JoniId){throw 'No recorded activation'}
  Write-Host 'At least five minutes must pass after activation.'
  Confirm-Demo 'DESACTIVAR'
  $res=Write-G POST "$r/roleAssignmentScheduleRequests" @{action='selfDeactivate';principalId=$state.JoniId;roleDefinitionId=$state.RolId;directoryScopeId='/';justification='AB650 Lab 3 - Tarea finalizada'}
  [pscustomobject]@{Action=$res.action;Status=$res.status;Id=$res.id}
 }
 'RemoveEligibility' {
  $a=@(Pair 'roleAssignmentScheduleInstances');$e=@(Pair 'roleEligibilityScheduleInstances')
  if($a.Count -ne 0 -or $e.Count -ne 1 -or $e[0].roleEligibilityScheduleId -ne $state.ElegibilidadId -or $e[0].directoryScopeId -ne '/'){throw 'Unexpected assignments; no changes'}
  Confirm-Demo 'RETIRAR'
  $res=Write-G POST "$r/roleEligibilityScheduleRequests" @{action='adminRemove';principalId=$state.JoniId;roleDefinitionId=$state.RolId;directoryScopeId='/';justification='AB650 Lab 3 - Limpieza'}
  [pscustomobject]@{Action=$res.action;Status=$res.status;Id=$res.id}
 }
}
