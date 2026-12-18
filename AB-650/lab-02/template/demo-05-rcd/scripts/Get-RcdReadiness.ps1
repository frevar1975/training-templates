# AB-650 Demo 02.5 - read-only readiness inventory, no license or site changes.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [ValidateSet('SPO','Graph')]
    [string]$Mode
)
$ErrorActionPreference = 'Stop'
$prefix = $Tenant.Split('.')[0]
$siteUrl = "https://$prefix.sharepoint.com/sites/AB650-Finance-Review"
if ($Mode -eq 'SPO') {
    $site = Get-SPOSite -Identity $siteUrl -ErrorAction Stop
    if (!$site -or $site.Url -ne $siteUrl -or $site.Title -ne 'AB650-Finance-Review' -or
        $site.Template -ne 'SITEPAGEPUBLISHING#0') { throw 'Unexpected lab site.' }
    $property = $site.PSObject.Properties['RestrictContentOrgWideSearch']
    [PSCustomObject]@{
        Site = $site.Title
        Url = $site.Url
        ParameterAvailable = (Get-Command Set-SPOSite -ErrorAction Stop).Parameters.ContainsKey('RestrictContentOrgWideSearch')
        PropertyAvailable = ($null -ne $property)
        RCD = $(if ($null -ne $property) { $property.Value } else { 'Unavailable' })
    }
    Get-SPOSiteGroup -Site $siteUrl -ErrorAction Stop |
        Where-Object { $_.LoginName -in @('AB650-Review-Finance','AB650-Review-Internal') } |
        Select-Object LoginName,Roles,Users
} else {
    $ctx = Get-MgContext
    if (!$ctx -or !$ctx.Account -or $ctx.Account.Split('@')[-1] -ne $Tenant) {
        throw 'Connect Graph to the lab tenant first.'
    }
    if (-not ('Organization.Read.All' -in $ctx.Scopes -or 'LicenseAssignment.Read.All' -in $ctx.Scopes)) {
        throw 'Missing read-only license inventory permission.'
    }
    $next = 'https://graph.microsoft.com/v1.0/subscribedSkus'
    do {
        $response = Invoke-MgGraphRequest -Method GET -Uri $next -ErrorAction Stop
        $response.value | ForEach-Object {
            [PSCustomObject]@{
                License = $_.skuPartNumber
                Total = $_.prepaidUnits.enabled
                Assigned = $_.consumedUnits
            }
        }
        $next = $response.'@odata.nextLink'
    } while ($next)
    Write-Host '[INFO] Review Microsoft Copilot and SAM entitlements manually; a SKU inventory alone is not an entitlement check.'
}
# No calls change tenant settings, licenses, group membership or permissions.
