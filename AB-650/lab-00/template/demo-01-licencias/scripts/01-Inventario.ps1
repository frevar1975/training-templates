[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$TenantDomain,
    [string]$SkuName = 'DEVELOPERPACK_E5'
)
$ErrorActionPreference = 'Stop'
Connect-MgGraph -TenantId $TenantDomain -Scopes 'User.Read.All','Organization.Read.All' -ContextScope Process -NoWelcome
$org = Get-MgOrganization -Property Id,DisplayName,VerifiedDomains
$org | Select-Object DisplayName,Id | Format-Table -AutoSize
$org.VerifiedDomains | Select-Object Name,IsDefault,IsInitial | Format-Table -AutoSize
$skus = Get-MgSubscribedSku -All
$skus | Select-Object SkuPartNumber,
    @{N='Total';E={$_.PrepaidUnits.Enabled}},
    @{N='Asignadas';E={$_.ConsumedUnits}},
    @{N='Disponibles';E={$_.PrepaidUnits.Enabled - $_.ConsumedUnits}} | Format-Table -AutoSize
$sku = $skus | Where-Object SkuPartNumber -eq $SkuName
if (@($sku).Count -ne 1) { throw "SKU no encontrado o ambiguo: $SkuName" }
$users = Get-MgUser -All -Property Id,DisplayName,UserPrincipalName,AccountEnabled,AssignedLicenses |
    Where-Object { $_.AssignedLicenses.SkuId -contains $sku.SkuId }
$users | Sort-Object DisplayName | Select-Object DisplayName,UserPrincipalName,AccountEnabled | Format-Table -AutoSize
Write-Host "Usuarios con SKU seleccionado: $(@($users).Count)"
