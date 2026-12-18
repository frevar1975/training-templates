#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')]
    [string]$TenantDomain,
    [ValidateSet('Inspect','Simulate')]
    [string]$Stage = 'Inspect'
)
$ErrorActionPreference = 'Stop'

function Test-AB650Privacy {
    param(
        [Parameter(Mandatory=$true)][bool]$ConcealedNames,
        [Parameter(Mandatory=$true)][string]$Scenario
    )
    $status = if ($ConcealedNames) { 'CONFORME' } else { 'NO CONFORME' }
    [PSCustomObject]@{
        Escenario = $Scenario
        Politica = 'Ocultar identidades en informes'
        Esperado = $true
        Observado = $ConcealedNames
        Estado = $status
    }
}

if ($Stage -eq 'Simulate') {
    @(
        Test-AB650Privacy -ConcealedNames $false -Scenario 'Incumplimiento ficticio'
        Test-AB650Privacy -ConcealedNames $true -Scenario 'Remediacion ficticia'
    ) | Format-Table -AutoSize
    Write-Host '[OK] Simulacion local. No se realizaron cambios en Microsoft 365.'
    return
}

Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
Import-Module Microsoft.Graph.Identity.DirectoryManagement -ErrorAction Stop
Connect-MgGraph -TenantId $TenantDomain -Scopes 'Organization.Read.All','ReportSettings.Read.All' -ContextScope Process -NoWelcome -ErrorAction Stop
$context = Get-MgContext
if (!$context -or $context.AuthType -ne 'Delegated' -or !$context.TenantId) {
    throw 'No se pudo confirmar la conexion delegada.'
}
$org = @(Get-MgOrganization -Property DisplayName,Id,CountryLetterCode,PreferredLanguage,VerifiedDomains -ErrorAction Stop)
if ($org.Count -ne 1 -or $org[0].Id -ne $context.TenantId -or $TenantDomain -notin @($org[0].VerifiedDomains.Name)) {
    throw 'La organizacion consultada no coincide con el dominio configurado.'
}
$org[0] | Select-Object DisplayName,CountryLetterCode,PreferredLanguage | Format-List
$org[0].VerifiedDomains | Select-Object Name,IsDefault,IsInitial | Format-Table -AutoSize
$privacy = Invoke-MgGraphRequest -Method GET -Uri 'https://graph.microsoft.com/v1.0/admin/reportSettings' -ErrorAction Stop
if ($privacy.displayConcealedNames -isnot [bool]) {
    throw 'No se pudo verificar el valor booleano de privacidad.'
}
Test-AB650Privacy -ConcealedNames $privacy.displayConcealedNames -Scenario 'Tenant real (solo lectura)' | Format-List
Write-Host '[OK] Diagnostico terminado. No se realizaron cambios en Microsoft 365.'
