[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$TenantDomain,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string[]]$UserPrincipalNames,
    [string]$SkuName = 'DEVELOPERPACK_E5',
    [switch]$Apply
)
$ErrorActionPreference = 'Stop'
$scopes = @('User.Read.All','Organization.Read.All')
if ($Apply) { $scopes += 'LicenseAssignment.ReadWrite.All' }
Connect-MgGraph -TenantId $TenantDomain -Scopes $scopes -ContextScope Process -NoWelcome
$sku = Get-MgSubscribedSku -All | Where-Object SkuPartNumber -eq $SkuName
if (@($sku).Count -ne 1) { throw "SKU no encontrado o ambiguo: $SkuName" }
$account = (Get-MgContext).Account
foreach ($upn in ($UserPrincipalNames | Select-Object -Unique)) {
    if ($upn -eq $account -or $upn -notlike "*@$TenantDomain") {
        Write-Warning "Omitido por proteccion de cuenta o dominio: $upn"
        continue
    }
    try {
        $u = Get-MgUser -UserId $upn -Property Id,UserPrincipalName,LicenseAssignmentStates -ErrorAction Stop
        if (!$u -or !$u.Id -or $u.UserPrincipalName -ne $upn) { throw "No se pudo verificar el UPN exacto: $upn" }
        $state = $u.LicenseAssignmentStates | Where-Object { $_.SkuId -eq $sku.SkuId }
        if (!$state -or ($state | Where-Object {$_.AssignedByGroup})) {
            Write-Warning "Omitido (sin asignacion directa o asignado por grupo): $upn"
            continue
        }
        if (!$Apply) {
            Write-Host "[VISTA PREVIA] $upn : licencia $SkuName" -ForegroundColor Cyan
            continue
        }
        if ($PSCmdlet.ShouldProcess($upn,"Retirar exclusivamente $SkuName")) {
            Set-MgUserLicense -UserId $u.Id -AddLicenses @() -RemoveLicenses @($sku.SkuId.ToString()) | Out-Null
            Write-Host "[OK] Licencia retirada: $upn" -ForegroundColor Green
        }
    }
    catch { Write-Warning "[ERROR] ${upn}: $_" }
}
Get-MgSubscribedSku -All | Where-Object SkuPartNumber -eq $SkuName |
    Select-Object SkuPartNumber,@{N='Total';E={$_.PrepaidUnits.Enabled}},@{N='Asignadas';E={$_.ConsumedUnits}},@{N='Disponibles';E={$_.PrepaidUnits.Enabled - $_.ConsumedUnits}} |
    Format-Table -AutoSize
