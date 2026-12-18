#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]{0,62}\.onmicrosoft\.com$')][string]$Tenant,
    [Parameter(Mandatory=$true)][ValidateSet('Inspect','Setup','Delegate','Enable','Verify','Reset')][string]$Mode,
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$')][string]$HelpdeskAlias = 'adeyoung',
    [switch]$Apply
)
$ErrorActionPreference = 'Stop'
if ($Tenant -in @('tu-tenant.onmicrosoft.com','yourtenant.onmicrosoft.com')) { throw 'Use a real authorized lab domain.' }
$write = $Mode -in @('Setup','Delegate','Enable','Reset')
if ($write -and !$Apply) { throw 'Write modes require -Apply.' }
Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
$scopes = @('User.Read.All','AdministrativeUnit.Read.All','RoleManagement.Read.Directory')
if ($Mode -eq 'Setup') { $scopes += 'AdministrativeUnit.ReadWrite.All' }
if ($Mode -in @('Delegate','Reset')) { $scopes += 'RoleManagement.ReadWrite.Directory' }
if ($Mode -in @('Enable','Reset')) { $scopes += 'User.EnableDisableAccount.All' }
# Tenant is explicitly passed on every run; sign in as the instructor, never as the delegate.
Connect-MgGraph -TenantId $Tenant -Scopes $scopes -ContextScope Process -NoWelcome -ErrorAction Stop
$ctx = Get-MgContext
if (!$ctx -or $ctx.AuthType -ne 'Delegated' -or
    $ctx.Account -notlike "*@$Tenant" -or $ctx.Account -eq "$HelpdeskAlias@$Tenant") {
    throw 'Use an authorized instructor account in the specified lab tenant.'
}
$base = 'https://graph.microsoft.com/v1.0'
$auName = 'AB650-L3-Regional-Operations'
$description = 'AB650 Lab 3 - Delegacion Helpdesk reproducible'
$people = [ordered]@{
    'ab650-l3-priya' = 'AB650 Priya Shah'
    'ab650-l3-jamie' = 'AB650 Jamie Chen'
    'ab650-l3-alex' = 'AB650 Alex Morgan'
    'ab650-l3-dana' = 'AB650 Dana Reyes'
    'ab650-l3-sam' = 'AB650 Sam Okafor'
}
function Get-List([string]$Uri,[hashtable]$Headers=@{}) {
    do {
        $r = Invoke-MgGraphRequest -Method GET -Uri $Uri -Headers $Headers -ErrorAction Stop
        foreach ($item in $r.value) { if ($item) { $item } }
        $Uri = $r.'@odata.nextLink'
    } while ($Uri)
}
function Read-User([string]$Alias,[string]$ExpectedName) {
    $uri = ('{0}/users/{1}@{2}?$select=id,displayName,userPrincipalName,accountEnabled,assignedLicenses' -f $base,$Alias,$Tenant)
    $u = Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop
    if (!$u.id -or $u.displayName -ne $ExpectedName -or $u.userPrincipalName -ne "$Alias@$Tenant" -or $null -eq $u.accountEnabled) {
        throw "Unexpected identity or state: $Alias"
    }
    $u
}
function Get-Unit {
    $filter = [uri]::EscapeDataString("displayName eq '$auName'")
    $found = @(Get-List ('{0}/directory/administrativeUnits?$filter={1}' -f $base,$filter))
    if ($found.Count -gt 1) { throw 'Duplicate administrative unit; stop.' }
    if ($found.Count -eq 1) {
        $u = $found[0]
        if ($u.description -ne $description -or $u.isMemberManagementRestricted -or
            $u.membershipType -notin @('assigned',$null)) { throw 'Unit is outside this demo.' }
        $u
    }
}
function Get-Effective([string]$Id) {
    $f = [uri]::EscapeDataString("principalId eq '$Id'")
    Get-List ('https://graph.microsoft.com/beta/roleManagement/directory/transitiveRoleAssignments?$count=true&$filter={0}' -f $f) @{ConsistencyLevel='eventual'}
}
function Get-Direct([string]$Id) {
    $f = [uri]::EscapeDataString("principalId eq '$Id'")
    Get-List ('{0}/roleManagement/directory/roleAssignments?$filter={1}' -f $base,$f)
}
function Get-Role([string]$Id) {
    Invoke-MgGraphRequest -Method GET -Uri "$base/roleManagement/directory/roleDefinitions/$Id" -ErrorAction Stop
}
function Get-Members($Unit) {
    if ($Unit) { Get-List "$base/directory/administrativeUnits/$($Unit.id)/members" }
}
function Confirm-ExactMembers($Unit) {
    if (!$Unit) { throw 'Run Setup first.' }
    $ids = @(Get-Members $Unit | ForEach-Object { $_.id })
    if ($ids.Count -ne $expectedIds.Count -or @($expectedIds | Where-Object { $_ -notin $ids }).Count -gt 0) {
        throw 'Unexpected membership. Inspect; no changes made.'
    }
}
function Confirm-NoRoles($User) {
    if (@(Get-Effective $User.id).Count -gt 0) { throw "Unexpected administrative assignment: $($User.displayName)" }
}
function Confirm-DelegateRoles($Unit) {
    foreach ($a in @(Get-Effective $allan.id)) {
        $r = Get-Role $a.roleDefinitionId
        $allowedDevice = $r.displayName -eq 'Cloud Device Administrator' -and $a.directoryScopeId -like '/administrativeUnits/*' -and $a.directoryScopeId -ne "/administrativeUnits/$($Unit.id)"
        $allowedDemo = $r.id -eq $helpdesk.id -and $Unit -and $a.directoryScopeId -eq "/administrativeUnits/$($Unit.id)"
        if (!$allowedDevice -and !$allowedDemo) { throw "Unexpected effective role: $($r.displayName) / $($a.directoryScopeId). Stop." }
    }
}
function Set-Enabled($User,[bool]$Enabled) {
    $body = @{accountEnabled=$Enabled} | ConvertTo-Json -Compress
    Invoke-MgGraphRequest -Method PATCH -Uri "$base/users/$($User.id)" -Body $body -ContentType 'application/json' -ErrorAction Stop | Out-Null
    $fresh = Read-User ($User.userPrincipalName.Split('@')[0]) $User.displayName
    if ($fresh.accountEnabled -ne $Enabled) { throw "State not yet confirmed for $($User.displayName); inspect again." }
    Write-Host "[OK] $($User.displayName): accountEnabled = $Enabled" -ForegroundColor Green
}
$users = @{}
foreach ($alias in $people.Keys) { $users[$alias] = Read-User $alias $people[$alias] }
$allan = Read-User $HelpdeskAlias 'Allan Deyoung'
if (!$allan.accountEnabled) { throw 'Helpdesk demo account is disabled.' }
$expectedIds = @($people.Keys | Where-Object { $_ -ne 'ab650-l3-sam' } | ForEach-Object { $users[$_].id })
$roleFilter = [uri]::EscapeDataString("displayName eq 'Helpdesk Administrator'")
$roles = @(Get-List ('{0}/roleManagement/directory/roleDefinitions?$filter={1}' -f $base,$roleFilter) | Where-Object {$_.isBuiltIn})
if ($roles.Count -ne 1) { throw 'Built-in role not uniquely identified.' }
$helpdesk = $roles[0]
$unit = Get-Unit
function Show-State {
    $currentUnit = Get-Unit
    $memberIds = @(Get-Members $currentUnit | ForEach-Object { $_.id })
    Write-Host ('Unit: {0}; members: {1}' -f $(if($currentUnit){$currentUnit.displayName}else{'Absent'}),$memberIds.Count)
    foreach ($alias in $people.Keys) {
        $u = Read-User $alias $people[$alias]
        [pscustomobject]@{User=$u.displayName;Enabled=$u.accountEnabled;InUnit=($u.id -in $memberIds);Licenses=@($u.assignedLicenses | Where-Object {$_}).Count}
    }
    foreach ($a in @(Get-Effective $allan.id)) {
        $r = Get-Role $a.roleDefinitionId
        Write-Host ('Allan: {0} | {1}' -f $r.displayName,$a.directoryScopeId)
    }
}
if (!$write) {
    Show-State
    if ($Mode -eq 'Inspect') {
        foreach ($alias in @('ab650-l3-dana','ab650-l3-sam')) { Confirm-NoRoles $users[$alias] }
        Confirm-DelegateRoles $unit
    }
    return
}
if ((Read-Host "Type $($Mode.ToUpperInvariant()) to confirm changes in $Tenant") -cne $Mode.ToUpperInvariant()) { throw 'Cancelled.' }
switch ($Mode) {
    'Setup' {
        Confirm-DelegateRoles $unit
        foreach ($alias in @('ab650-l3-dana','ab650-l3-sam')) { Confirm-NoRoles $users[$alias] }
        if (!$unit) {
            $body = @{displayName=$auName;description=$description;membershipType='assigned';isMemberManagementRestricted=$false} | ConvertTo-Json
            $unit = Invoke-MgGraphRequest -Method POST -Uri "$base/directory/administrativeUnits" -Body $body -ContentType 'application/json' -ErrorAction Stop
            if (!$unit.id) { throw 'Unit creation not confirmed.' }
        }
        $memberIds = @(Get-Members $unit | ForEach-Object { $_.id })
        if (@($memberIds | Where-Object { $_ -notin $expectedIds }).Count -gt 0) { throw 'Unexpected members; stop.' }
        foreach ($id in $expectedIds) {
            if ($id -notin $memberIds) {
                $body = @{'@odata.id'="$base/users/$id"} | ConvertTo-Json
                Invoke-MgGraphRequest -Method POST -Uri ($base + '/directory/administrativeUnits/' + $unit.id + '/members/$ref') -Body $body -ContentType 'application/json' -ErrorAction Stop | Out-Null
            }
        }
        Confirm-ExactMembers $unit
        Write-Host '[OK] Unit and four members confirmed.' -ForegroundColor Green
    }
    'Delegate' {
        Confirm-ExactMembers $unit
        Confirm-DelegateRoles $unit
        foreach ($alias in @('ab650-l3-dana','ab650-l3-sam')) { Confirm-NoRoles $users[$alias] }
        $premium = @(Get-List "$base/users/$($allan.id)/licenseDetails" | ForEach-Object { $_.servicePlans } | Where-Object {$_.servicePlanName -in @('AAD_PREMIUM','AAD_PREMIUM_P2') -and $_.provisioningStatus -eq 'Success'})
        if ($premium.Count -eq 0) { throw 'Entra P1/P2 service plan not confirmed for Allan.' }
        $scope = "/administrativeUnits/$($unit.id)"
        $matches = @(Get-Direct $allan.id | Where-Object {$_.roleDefinitionId -eq $helpdesk.id -and $_.directoryScopeId -eq $scope})
        if ($matches.Count -gt 1) { throw 'Duplicate assignment; inspect.' }
        if ($matches.Count -eq 0) {
            $body = @{principalId=$allan.id;roleDefinitionId=$helpdesk.id;directoryScopeId=$scope} | ConvertTo-Json
            $a = Invoke-MgGraphRequest -Method POST -Uri "$base/roleManagement/directory/roleAssignments" -Body $body -ContentType 'application/json' -ErrorAction Stop
            if (!$a.id -or $a.directoryScopeId -ne $scope -or $a.principalId -ne $allan.id -or $a.roleDefinitionId -ne $helpdesk.id) { throw 'Assignment not confirmed; inspect before retry.' }
        }
        Write-Host "[OK] Helpdesk assigned only to $scope" -ForegroundColor Green
    }
    'Enable' {
        Confirm-ExactMembers $unit
        Confirm-DelegateRoles $unit
        $scope = "/administrativeUnits/$($unit.id)"
        if (@(Get-Direct $allan.id | Where-Object {$_.roleDefinitionId -eq $helpdesk.id -and $_.directoryScopeId -eq $scope}).Count -ne 1) { throw 'Run Delegate first.' }
        foreach ($alias in @('ab650-l3-dana','ab650-l3-sam')) { Confirm-NoRoles $users[$alias] }
        foreach ($alias in @('ab650-l3-dana','ab650-l3-sam')) {
            if (!$users[$alias].accountEnabled) { Set-Enabled $users[$alias] $true }
        }
        Write-Host 'Test immediately and run Reset afterwards. Do not publish temporary passwords.'
    }
    'Reset' {
        # Disable the two dedicated accounts even if membership has drifted.
        foreach ($alias in @('ab650-l3-dana','ab650-l3-sam')) {
            if ($users[$alias].accountEnabled) { Set-Enabled $users[$alias] $false }
        }
        if ($unit) {
            $scope = "/administrativeUnits/$($unit.id)"
            $matches = @(Get-Direct $allan.id | Where-Object {$_.principalId -eq $allan.id -and $_.roleDefinitionId -eq $helpdesk.id -and $_.directoryScopeId -eq $scope})
            if ($matches.Count -gt 1) { throw 'Duplicate assignment; inspect before removal.' }
            if ($matches.Count -eq 1) {
                Invoke-MgGraphRequest -Method DELETE -Uri "$base/roleManagement/directory/roleAssignments/$($matches[0].id)" -ErrorAction Stop | Out-Null
                if (@(Get-Direct $allan.id | Where-Object {$_.id -eq $matches[0].id}).Count -gt 0) { throw 'Removal not yet confirmed; inspect again.' }
            }
        }
        if ($unit) { Write-Host '[OK] Demo assignment absent; original roles and unit preserved.' -ForegroundColor Green } else { Write-Warning 'Unit absent. Confirm role state separately using Inspect.' }
    }
}
Show-State
