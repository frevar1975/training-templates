# AB-650 Demo 02.2 - Run after Connect-MicrosoftTeams in a dedicated session.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [string]$AdminUpn,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Prepare','Status','RestrictLynne','RestoreLynne')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
if ($AdminUpn -notlike "*@$Tenant") { throw 'Admin must belong to the specified demo tenant.' }
$name = 'AB650-DealRoom'
$description = 'AB650 Lab 2 - Colaboracion reproducible'
$channelName = 'Negotiation'
$channelDescription = 'AB650 Lab 2 - Canal privado de prueba'
$isaiah = "IsaiahL@$Tenant"
$lynne = "LynneR@$Tenant"
$team = @(Get-Team -DisplayName $name -ErrorAction Stop | Where-Object {$_.DisplayName -eq $name})
if ($team.Count -eq 0) {
    if ($Action -ne 'Prepare') { throw 'Prepare the demo team first.' }
    $team = @(New-Team -DisplayName $name -MailNickName 'ab650-dealroom' -Description $description -Visibility Private -ErrorAction Stop)
}
if ($team.Count -ne 1 -or $team[0].Description -ne $description -or $team[0].Visibility -ne 'Private') {
    throw 'Team does not match the authorized demo. Stop and review.'
}
$id = $team[0].GroupId
$teamUsers = @(Get-TeamUser -GroupId $id -ErrorAction Stop)
if (!($teamUsers | Where-Object {$_.User -eq $AdminUpn -and $_.Role -eq 'Owner'})) {
    throw 'Expected demo administrator owner not found. Wait for provisioning or review the team.'
}
if ($Action -eq 'Prepare') {
    $targets = @(
        @{Alias='MeganB';Role='Owner'}
        @{Alias='AlexW';Role='Owner'}
        @{Alias='IsaiahL';Role='Member'}
        @{Alias='LynneR';Role='Member'}
        @{Alias='JoniS';Role='Member'}
    )
    foreach ($target in $targets) {
        $upn = "$($target.Alias)@$Tenant"
        $present = @($teamUsers | Where-Object {$_.User -eq $upn})
        if ($present.Count -eq 0) {
            Add-TeamUser -GroupId $id -User $upn -Role $target.Role -ErrorAction Stop
        } elseif ($target.Role -notin $present.Role) { throw "Unexpected team role for $upn. Review manually." }
    }
    $teamUsers = @(Get-TeamUser -GroupId $id -ErrorAction Stop)
    foreach ($target in $targets) {
        if (!($teamUsers | Where-Object {$_.User -eq "$($target.Alias)@$Tenant" -and $_.Role -eq $target.Role})) {
            throw 'Team role not yet confirmed. Wait and run Prepare again.'
        }
    }
}
$channels = @(Get-TeamChannel -GroupId $id -ErrorAction Stop | Where-Object {$_.DisplayName -eq $channelName})
if ($channels.Count -eq 0) {
    if ($Action -ne 'Prepare') { throw 'Private channel not found. Run Prepare.' }
    New-TeamChannel -GroupId $id -DisplayName $channelName -Description $channelDescription -MembershipType Private -Owner $AdminUpn -ErrorAction Stop | Out-Null
    $channels = @(Get-TeamChannel -GroupId $id -ErrorAction Stop | Where-Object {$_.DisplayName -eq $channelName})
}
if ($channels.Count -ne 1 -or $channels[0].MembershipType -ne 'Private' -or $channels[0].Description -ne $channelDescription) {
    throw 'Channel does not match the demo or is not yet visible. Stop and review.'
}
function Get-ChannelMembers {
    Get-TeamChannelUser -GroupId $id -DisplayName $channelName -ErrorAction Stop
}
$members = @(Get-ChannelMembers)
if (!($members | Where-Object {$_.User -eq $AdminUpn -and $_.Role -eq 'Owner'})) {
    throw 'Expected channel administrator owner not found. Stop and review.'
}
if ($Action -eq 'Prepare') {
    foreach ($upn in @($isaiah,$lynne)) {
        if ($upn -notin $members.User) {
            Add-TeamChannelUser -GroupId $id -DisplayName $channelName -User $upn -ErrorAction Stop
        }
    }
    $members = @(Get-ChannelMembers)
    $role = $members | Where-Object {$_.User -eq $isaiah}
    if (!$role) { throw 'Isaiah membership not yet confirmed. Wait and rerun Prepare.' }
    if ($role.Role -eq 'Member') {
        Add-TeamChannelUser -GroupId $id -DisplayName $channelName -User $isaiah -Role Owner -ErrorAction Stop
    }
}
if ($Action -in @('RestrictLynne','RestoreLynne')) {
    if (!($teamUsers | Where-Object {$_.User -eq $lynne -and $_.Role -eq 'Member'})) {
        throw 'Expected Lynne team membership not found. Stop.'
    }
    $existing = @($members | Where-Object {$_.User -eq $lynne})
    if ($existing.Count -gt 1 -or ($existing.Count -eq 1 -and $existing[0].Role -ne 'Member')) {
        throw 'Unexpected channel membership for Lynne. No change made.'
    }
    if ($Action -eq 'RestrictLynne' -and $existing.Count -eq 1) {
        $null = Get-Command Remove-TeamChannelUser -ErrorAction Stop
        if ((Read-Host "Remove only $lynne from private channel $name/$channelName (YES)") -ne 'YES') { throw 'Canceled.' }
        Remove-TeamChannelUser -GroupId $id -DisplayName $channelName -User $lynne -ErrorAction Stop
    }
    if ($Action -eq 'RestoreLynne' -and $existing.Count -eq 0) {
        if ((Read-Host "Restore only $lynne to private channel $name/$channelName (YES)") -ne 'YES') { throw 'Canceled.' }
        Add-TeamChannelUser -GroupId $id -DisplayName $channelName -User $lynne -ErrorAction Stop
    }
}
$members = @(Get-ChannelMembers)
Get-TeamUser -GroupId $id -ErrorAction Stop | ForEach-Object {
    $u = $_
    $m = $members | Where-Object {$_.User -eq $u.User}
    [PSCustomObject]@{
        User = $u.Name
        TeamRole = $u.Role
        ListedInPrivateChannel = ($null -ne $m)
        ChannelRole = if ($m) {$m.Role} else {'Not a member'}
    }
}
# Membership listing is not a live test of access. Do not grant any other users automatically.
