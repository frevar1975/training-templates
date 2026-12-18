# Restores ONLY the backed-up PIM rules and CA policy created by the lab.
# Compatible with the original PIM-Run-*.json and consolidated Demo03-5 run.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$RunFile,[Parameter(Mandatory)][string]$AdminUPN,[switch]$Apply)
$ErrorActionPreference='Stop'
$s=Get-Content -LiteralPath $RunFile -Raw|ConvertFrom-Json
$b=Get-Content -LiteralPath $s.Backup -Raw|ConvertFrom-Json
if(!$s.TenantId -or !$s.JoniId -or $s.TenantId -ne $b.TenantId -or $s.RolId -ne $b.RolId -or !$b.PoliticaId -or $AdminUPN -notlike "*@$($s.Tenant)"){throw 'Run/backup/administrator mismatch.'}
$g='https://graph.microsoft.com/v1.0';$r="$g/roleManagement/directory";$p="$g/policies/roleManagementPolicies/$($b.PoliticaId)/rules";$ca="$g/identity/conditionalAccess/policies"
function Get-G($uri){Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop}
function List-G($uri){do{$resp=Get-G $uri;$resp.value|Where-Object {$_};$uri=$resp.'@odata.nextLink'}while($uri)}
function Patch-G($uri,$body){Invoke-MgGraphRequest -Method PATCH -Uri $uri -Body ($body|ConvertTo-Json -Depth 40) -ContentType 'application/json' -ErrorAction Stop}
function Body($rule){
 $v=[ordered]@{'@odata.type'=$rule.'@odata.type'}
 switch($rule.id){
 'Expiration_EndUser_Assignment'{$v.maximumDuration=$rule.maximumDuration;$v.isExpirationRequired=$rule.isExpirationRequired}
 'Enablement_EndUser_Assignment'{$v.enabledRules=@($rule.enabledRules|Sort-Object)}
 'Approval_EndUser_Assignment'{$v.setting=$rule.setting}
 default{throw 'Unexpected rule'}
 };$v
}
if(Get-MgContext){Disconnect-MgGraph|Out-Null}
Connect-MgGraph -TenantId $s.TenantId -Scopes 'User.Read','RoleManagement.Read.Directory','RoleManagementPolicy.ReadWrite.Directory','Policy.Read.All','Policy.ReadWrite.ConditionalAccess' -LoginHint $AdminUPN -ContextScope Process -NoWelcome -ErrorAction Stop|Out-Null
$ctx=Get-MgContext;$me=Get-G "$g/me"
if($ctx.TenantId -ne $s.TenantId -or $ctx.Account -ine $AdminUPN -or $me.userPrincipalName -ine $AdminUPN){throw 'Wrong tenant or administrator'}
$role=Get-G "$r/roleDefinitions/$($s.RolId)"
if($role.displayName -ne 'Message Center Reader'){throw 'Unexpected role'}
$f=[Uri]::EscapeDataString("roleDefinitionId eq '$($s.RolId)'")
foreach($c in @('roleAssignmentScheduleInstances','roleEligibilityScheduleInstances')){
 if(@(List-G "$r/${c}?`$filter=$f").Count){throw "Role has assignments: $c. Remove only the exact demo assignments first."}
}
foreach($c in @('roleAssignmentScheduleRequests','roleEligibilityScheduleRequests')){
 if(@(List-G "$r/${c}?`$filter=$f"|Where-Object {$_.status -match '^Pending|^Provisioning$|^AdminApproved$'}).Count){throw 'Role has pending requests. Review before restoring.'}
}
$f=[Uri]::EscapeDataString("scopeId eq '/' and scopeType eq 'DirectoryRole' and roleDefinitionId eq '$($s.RolId)'")
$pa=@(List-G "$g/policies/roleManagementPolicyAssignments?`$filter=$f")
if($pa.Count -ne 1 -or $pa[0].policyId -ne $b.PoliticaId){throw 'Policy mapping changed'}
$ids=@('Expiration_EndUser_Assignment','Enablement_EndUser_Assignment','Approval_EndUser_Assignment')
$restore=@()
foreach($id in $ids){
 $olds=@($b.Reglas|Where-Object id -eq $id)
 if($olds.Count -ne 1){throw "Rule missing in backup: $id"}
 $old=$olds[0];$now=Get-G "$p/$id"
 if($now.'@odata.type' -ne $old.'@odata.type'){throw "Rule type mismatch: $id"}
 # Refuse unexpected modifications. For approval use exact known demo settings or original equivalents.
 switch($id){
  'Expiration_EndUser_Assignment'{
   if(-not (($now.maximumDuration -eq $old.maximumDuration -and $now.isExpirationRequired -eq $old.isExpirationRequired) -or ($now.maximumDuration -eq 'PT4H' -and $now.isExpirationRequired -eq $true))){throw "Unexpected duration rule"}
  }
  'Enablement_EndUser_Assignment'{
   $cur=@($now.enabledRules|Sort-Object -Unique)-join ','
   $orig=@($old.enabledRules|Sort-Object -Unique)-join ','
   $desired=@(@($old.enabledRules)+@('MultiFactorAuthentication','Justification')|Sort-Object -Unique)-join ','
   if($cur -notin @($orig,$desired)){throw 'Unexpected enablement rule'}
  }
  'Approval_EndUser_Assignment'{
   if($now.setting.isApprovalRequired){
    $stage=@($now.setting.approvalStages)
    $users=@($stage|ForEach-Object {$_.primaryApprovers}|ForEach-Object {$_.userId}|Sort-Object)
    if($stage.Count -ne 1 -or ($users -join ',') -ne (@($s.Aprobadores|Sort-Object)-join ',') -or $now.setting.approvalMode -ne 'SingleStage' -or !$now.setting.isRequestorJustificationRequired -or !$stage[0].isApproverJustificationRequired -or $stage[0].approvalStageTimeOutInDays -ne 1 -or $stage[0].isEscalationEnabled -or $now.setting.isApprovalRequiredForExtension -ne $old.setting.isApprovalRequiredForExtension){throw 'Unexpected approval policy. Review manually.'}
   }elseif($old.setting.isApprovalRequired){throw 'Existing original approval workflow requires manual review.'}
  }
 }
 $restore+=@{Id=$id;Original=(Body $old);Current=(Body $now)}
 [pscustomobject]@{Rule=$id;Current=(Body $now|ConvertTo-Json -Depth 20 -Compress);Restore=(Body $old|ConvertTo-Json -Depth 20 -Compress)}
}
$caId=$s.CAPolicyId
# Legacy walkthrough stored the CA snapshot separately before enabling it.
if(!$caId -and !$s.Marker){
 $matches=@(Get-ChildItem (Split-Path $RunFile -Parent) -Filter 'CA-*.json'|ForEach-Object {Get-Content $_.FullName -Raw|ConvertFrom-Json}|Where-Object {$_.TenantId -eq $s.TenantId -and $_.Policy.displayName -eq 'AB650-L3-PIM-MFA-Joni' -and @($_.Policy.conditions.users.includeUsers).Count -eq 1 -and $_.Policy.conditions.users.includeUsers[0] -eq $s.JoniId})
 if($matches.Count -gt 1){throw 'Multiple CA snapshots: identify exact policy manually.'}
 if($matches.Count -eq 1){$caId=$matches[0].Policy.id}
}
$target=$null
if($caId){
 $target=List-G $ca|Where-Object id -eq $caId
 if($target){
  if($target.displayName -notlike 'AB650-L3-PIM-MFA-*' -or @($target.conditions.users.includeUsers).Count -ne 1 -or $target.conditions.users.includeUsers[0] -ne $s.JoniId -or $target.conditions.users.includeGroups -or $target.conditions.users.includeRoles -or $target.conditions.users.includeGuestsOrExternalUsers -or (@($target.grantControls.builtInControls)-join ',') -ne 'mfa' -or (@($target.conditions.applications.includeApplications)-join ',') -ne 'All'){throw 'CA policy no longer matches demo. Do not delete.'}
  [pscustomobject]@{RemovePolicy=$target.displayName;Id=$target.id;State=$target.state}
 }else{Write-Host 'Recorded CA policy is already absent.'}
}else{Write-Warning 'No CA ID recorded. If one was created, inspect Entra and remove only the exact demo policy manually.'}
if(!$Apply){Write-Host 'Review only. No changes. Run again with -Apply if correct.';return}
if((Read-Host 'Type RESTAURAR to restore the three rules and remove the recorded lab CA') -cne 'RESTAURAR'){throw 'Cancelled'}
foreach($item in $restore){
 Patch-G "$p/$($item.Id)" $item.Original|Out-Null
 $read=Get-G "$p/$($item.Id)"
 [pscustomobject]@{RestoredRule=$item.Id;Readback=(Body $read|ConvertTo-Json -Depth 40 -Compress)}
}
if($target){
 Invoke-MgGraphRequest -Method DELETE -Uri "$ca/$caId" -ErrorAction Stop|Out-Null
 if(@(List-G $ca|Where-Object id -eq $caId).Count){throw 'Recorded CA still present'}
 Write-Host '[OK] Recorded CA absent'
}
Write-Host 'Compare readback with original above. No consent grants or registered authentication methods were changed.'
