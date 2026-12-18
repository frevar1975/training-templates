# AB-650 Demo 02.3 - Use an authorized Teams PowerShell connection.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Prepare','Begin','Harden','Assign','Reset','Status')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
$policyName = 'AB650-DealRoom-Copilot'
$policyDescription = 'AB650 Lab 2 - Copilot reproducible'
$megan = "MeganB@$Tenant"
function Get-DirectPolicy {
    $u = Get-CsOnlineUser -Identity $megan -ErrorAction Stop
    return ([string]$u.TeamsMeetingPolicy).Trim() -replace '^Tag:',''
}
function Assert-Unassigned {
    # Fail closed if either inventory fails or any assignment is found.
    $direct = @(Get-CsOnlineUser -Filter {TeamsMeetingPolicy -eq 'AB650-DealRoom-Copilot'} -ErrorAction Stop)
    $groups = @(Get-CsGroupPolicyAssignment -PolicyType TeamsMeetingPolicy -ErrorAction Stop |
        Where-Object { (([string]$_.PolicyName).Trim() -replace '^Tag:','') -eq $policyName })
    if ($direct.Count -gt 0 -or $groups.Count -gt 0) {
        throw 'Demo policy has direct or group assignments. Review them; do not change the policy.'
    }
}
$null = Get-CsOnlineUser -Identity $megan -ErrorAction Stop
$matches = @(Get-CsTeamsMeetingPolicy -ErrorAction Stop |
    Where-Object { ([string]$_.Identity) -eq "Tag:$policyName" })
if ($matches.Count -eq 0) {
    if ($Action -ne 'Prepare') { throw 'Run Prepare first.' }
    New-CsTeamsMeetingPolicy -Identity $policyName -Description $policyDescription -Copilot Enabled -AllowTranscription $true -ErrorAction Stop | Out-Null
    $policy = Get-CsTeamsMeetingPolicy -Identity $policyName -ErrorAction Stop
} elseif ($matches.Count -eq 1) {
    $policy = $matches[0]
} else { throw 'Ambiguous policy. Stop.' }
if (([string]$policy.Identity) -ne "Tag:$policyName" -or $policy.Description -ne $policyDescription) {
    throw 'Not the authorized lab policy. Stop.'
}
switch ($Action) {
    'Prepare' { Write-Host '[OK] Policy identified. Existing settings preserved.' }
    'Begin' {
        Assert-Unassigned
        if ((Read-Host 'Set ONLY the unassigned demo policy to Enabled for the comparison (YES)') -ne 'YES') { throw 'Canceled.' }
        Set-CsTeamsMeetingPolicy -Identity $policyName -Copilot Enabled -AllowTranscription $true -ErrorAction Stop
    }
    'Harden' {
        Assert-Unassigned
        Set-CsTeamsMeetingPolicy -Identity $policyName -Copilot EnabledWithTranscript -AllowTranscription $true -ErrorAction Stop
    }
    'Assign' {
        if (([string]$policy.Copilot) -ne 'EnabledWithTranscript' -or !$policy.AllowTranscription) {
            throw 'Harden the policy first.'
        }
        $current = Get-DirectPolicy
        $assignments = @(Get-CsUserPolicyAssignment -Identity $megan -PolicyType TeamsMeetingPolicy -ErrorAction Stop)
        if ($current -eq $policyName) { Write-Host '[OK] Already assigned.' }
        elseif ($current -or $assignments.Count -gt 0) {
            throw 'Existing direct or inherited assignment. Do not override.'
        } else {
            if ((Read-Host "Temporarily assign the full demo meeting policy only to $megan (YES)") -ne 'YES') { throw 'Canceled.' }
            Grant-CsTeamsMeetingPolicy -Identity $megan -PolicyName $policyName -ErrorAction Stop
        }
    }
    'Reset' {
        $current = Get-DirectPolicy
        if ($current -eq $policyName) {
            if ((Read-Host "Remove ONLY demo direct assignment from $megan (YES)") -ne 'YES') { throw 'Canceled.' }
            Grant-CsTeamsMeetingPolicy -Identity $megan -PolicyName $null -ErrorAction Stop
        } elseif ($current) { throw 'Different direct assignment. No change made.' }
    }
    'Status' {}
}
Get-CsTeamsMeetingPolicy -Identity Global -ErrorAction Stop |
    Select-Object Identity,Copilot,AllowTranscription
Get-CsTeamsMeetingPolicy -Identity $policyName -ErrorAction Stop |
    Select-Object Identity,Copilot,AllowTranscription
Get-CsOnlineUser -Identity $megan -ErrorAction Stop |
    Select-Object DisplayName,TeamsMeetingPolicy
# Assignment may need time to propagate. No functional Copilot license or meeting test is implied.
