# AB-650 Demo 02.4 - use only a dedicated lab tenant and sample users.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [string]$Admin,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Prepare','Begin','Remediate','Status')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
$prefix = $Tenant.Split('.')[0]
$siteName = 'AB650-Finance-Review'
$siteUrl = "https://$prefix.sharepoint.com/sites/$siteName"
$finance = 'AB650-Review-Finance'
$internal = 'AB650-Review-Internal'
$members = @{
    $finance = @("PattiF@$Tenant")
    $internal = @("DiegoS@$Tenant","NestorW@$Tenant")
}
if ($Admin -notmatch '^[^@]+@[^@]+$' -or $Admin.Split('@')[-1] -ne $Tenant) {
    throw 'Administrator must belong to this lab domain.'
}
function Normalize-Login([string]$Login) {
    return ($Login -split '\|')[-1].Trim().ToLowerInvariant()
}
function Assert-Site {
    $s = Get-SPOSite -Identity $siteUrl -ErrorAction Stop
    if (!$s -or $s.Url -ne $siteUrl -or $s.Title -ne $siteName -or
        $s.Template -ne 'SITEPAGEPUBLISHING#0' -or
        (Normalize-Login $s.Owner) -ne (Normalize-Login $Admin)) {
        throw 'Site identity, template or owner does not match the lab. Stop.'
    }
}
function Get-CheckedGroup([string]$Name) {
    $g = Get-SPOSiteGroup -Site $siteUrl -Group $Name -ErrorAction Stop
    if (!$g -or $g.LoginName -ne $Name -or
        (Normalize-Login $g.OwnerLoginName) -ne (Normalize-Login $Admin)) {
        throw "Group identity or owner does not match: $Name"
    }
    $roles = @($g.Roles | Where-Object { $_ })
    if (@($roles | Where-Object { [string]$_ -ne 'Read' }).Count -gt 0) {
        throw "Unexpected permission levels in $Name. Review manually."
    }
    $known = @($members[$Name] | ForEach-Object { Normalize-Login $_ })
    $actual = @(Get-SPOUser -Site $siteUrl -Group $Name -Limit All -ErrorAction Stop |
        ForEach-Object { Normalize-Login $_.LoginName })
    if (@($actual | Where-Object { $_ -notin $known }).Count -gt 0) {
        throw "Unexpected members in $Name. No automated change."
    }
    return $g
}
if ($Action -eq 'Prepare') {
    if ((Read-Host 'Prepare ONLY the dedicated site and sample groups (YES)') -ne 'YES') { throw 'Canceled.' }
    $sites = @(Get-SPOSite -Limit All -ErrorAction Stop |
        Where-Object { $_.Url -eq $siteUrl })
    if ($sites.Count -eq 0) {
        $deleted = @(Get-SPODeletedSite -Limit All -ErrorAction Stop |
            Where-Object { $_.Url -eq $siteUrl })
        if ($deleted.Count -gt 0) { throw 'URL reserved in recycle bin; do not delete existing site.' }
        New-SPOSite -Title $siteName -Url $siteUrl -Owner $Admin -Template 'SITEPAGEPUBLISHING#0' -StorageQuota 1024 -ErrorAction Stop | Out-Null
    }
    Assert-Site
    $existing = @(Get-SPOSiteGroup -Site $siteUrl -Limit 1000 -ErrorAction Stop)
    foreach ($name in @($finance,$internal)) {
        if ($name -notin $existing.LoginName) {
            New-SPOSiteGroup -Site $siteUrl -Group $name -PermissionLevels 'Read' -ErrorAction Stop | Out-Null
        }
        $g = Get-CheckedGroup $name
        # Prepare starts from a safe baseline, before adding any missing users.
        if ($name -eq $internal -and $g.Roles -contains 'Read') {
            Set-SPOSiteGroup -Site $siteUrl -Identity $name -PermissionLevelsToRemove 'Read' -ErrorAction Stop | Out-Null
        }
        if ($name -eq $finance -and $g.Roles -notcontains 'Read') {
            Set-SPOSiteGroup -Site $siteUrl -Identity $name -PermissionLevelsToAdd 'Read' -ErrorAction Stop | Out-Null
        }
        $actual = @(Get-SPOUser -Site $siteUrl -Group $name -Limit All -ErrorAction Stop |
            ForEach-Object { Normalize-Login $_.LoginName })
        foreach ($upn in $members[$name]) {
            if ((Normalize-Login $upn) -notin $actual) {
                Add-SPOUser -Site $siteUrl -Group $name -LoginName $upn -ErrorAction Stop | Out-Null
            }
        }
    }
}
Assert-Site
$f = Get-CheckedGroup $finance
$i = Get-CheckedGroup $internal
if ($Action -in @('Begin','Remediate')) {
    foreach ($name in @($finance,$internal)) {
        $actual = @(Get-SPOUser -Site $siteUrl -Group $name -Limit All -ErrorAction Stop |
            ForEach-Object { Normalize-Login $_.LoginName })
        foreach ($upn in $members[$name]) {
            if ((Normalize-Login $upn) -notin $actual) { throw "Missing expected member in $name. Run Prepare." }
        }
    }
}
if ($Action -eq 'Begin') {
    if ($f.Roles -notcontains 'Read') { throw 'Finance baseline missing. Run Prepare.' }
    if ($i.Roles -notcontains 'Read') {
        if ((Read-Host 'Temporarily grant Read to the sample Internal group (YES)') -ne 'YES') { throw 'Canceled.' }
        Set-SPOSiteGroup -Site $siteUrl -Identity $internal -PermissionLevelsToAdd 'Read' -ErrorAction Stop | Out-Null
    }
}
if ($Action -eq 'Remediate' -and $i.Roles -contains 'Read') {
    Set-SPOSiteGroup -Site $siteUrl -Identity $internal -PermissionLevelsToRemove 'Read' -ErrorAction Stop | Out-Null
}
$f = Get-CheckedGroup $finance
$i = Get-CheckedGroup $internal
if ($Action -in @('Prepare','Remediate') -and ($f.Roles -notcontains 'Read' -or $i.Roles -contains 'Read')) {
    throw 'Safe baseline not confirmed. Check permissions before leaving the demo.'
}
if ($Action -eq 'Begin' -and $i.Roles -notcontains 'Read') { throw 'Lab grant not verified.' }
$f,$i | Select-Object LoginName,Roles,Users
# This reports the app-specific groups only, not the complete effective access.
