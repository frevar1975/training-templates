#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')]
    [string]$TenantDomain,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Health','Incidents','Connectivity','Simulate')]
    [string]$Stage
)
$ErrorActionPreference = 'Stop'

function Test-AB650Service {
    param(
        [string]$Servicio,
        [ValidateSet('Operativo','Degradado')][string]$Estado,
        [bool]$TCP
    )
    $diagnostico = if ($Estado -eq 'Operativo' -and $TCP) {
        'Investigar aplicacion y sintomas'
    } elseif ($Estado -eq 'Operativo' -and !$TCP) {
        'Investigar conectividad de red'
    } elseif ($Estado -eq 'Degradado' -and $TCP) {
        'Correlacionar con incidente Microsoft'
    } else {
        'Investigar servicio y conectividad'
    }
    [PSCustomObject]@{
        Servicio=$Servicio
        ServiceHealth=$Estado
        TCP443=$TCP
        Diagnostico=$diagnostico
    }
}

if ($Stage -eq 'Simulate') {
    Write-Host 'Cuatro casos ficticios: no se consulta ni modifica la red o el tenant.'
    @(
        Test-AB650Service -Servicio 'Caso 1' -Estado Operativo -TCP $true
        Test-AB650Service -Servicio 'Caso 2' -Estado Operativo -TCP $false
        Test-AB650Service -Servicio 'Caso 3' -Estado Degradado -TCP $true
        Test-AB650Service -Servicio 'Caso 4' -Estado Degradado -TCP $false
    ) | Format-Table -AutoSize
    return
}

if ($Stage -eq 'Connectivity') {
    Get-Command Test-NetConnection -ErrorAction Stop | Out-Null
    $endpoints = @('login.microsoftonline.com','graph.microsoft.com','outlook.office365.com','teams.microsoft.com')
    @(foreach ($endpoint in $endpoints) {
        try {
            $tcp = Test-NetConnection -ComputerName $endpoint -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue -ErrorAction Stop
            if ($tcp -isnot [bool]) {throw 'No se obtuvo una respuesta booleana.'}
        } catch {
            $tcp = 'No determinado'
            Write-Warning "No se pudo ejecutar la prueba: $endpoint"
        }
        [PSCustomObject]@{Destino=$endpoint; Puerto=443; AccesoTCP=$tcp}
    }) | Format-Table -AutoSize
    Write-Host 'TCP 443 no valida la salud de la aplicacion, autenticacion, proxy, DNS completo ni calidad de red.'
    return
}

Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
Connect-MgGraph -TenantId $TenantDomain -Scopes 'ServiceHealth.Read.All' -ContextScope Process -NoWelcome -ErrorAction Stop
$context = Get-MgContext
if (!$context -or $context.AuthType -ne 'Delegated' -or !$context.TenantId) {
    throw 'No se pudo confirmar la conexion delegada.'
}
function Get-GraphPages([string]$Uri) {
    do {
        $endpoint = [uri]$Uri
        if (!$endpoint.IsAbsoluteUri -or $endpoint.Scheme -ne 'https' -or $endpoint.Host -ne 'graph.microsoft.com') {
            throw 'Vinculo Graph inesperado.'
        }
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -ErrorAction Stop
        if ($null -eq $page.value) {throw 'La respuesta no contiene una coleccion valida.'}
        $page.value
        $Uri = $page.'@odata.nextLink'
    } while ($Uri)
}

if ($Stage -eq 'Health') {
    $services = @(Get-GraphPages 'https://graph.microsoft.com/v1.0/admin/serviceAnnouncement/healthOverviews')
    if (!$services.Count) {
        Write-Warning 'No se recibieron servicios. No implica que todos esten operativos.'
        return
    }
    $summary = @(foreach ($service in $services) {
        [PSCustomObject]@{Servicio=$service.service; Estado=$service.status}
    })
    Write-Host "Servicios recibidos: $($summary.Count)"
    $summary | Format-Table -AutoSize
    Write-Host 'Resumen por estado:'
    $summary | Group-Object Estado | Select-Object @{N='Estado';E={$_.Name}},Count | Format-Table -AutoSize
    Write-Host 'Servicios que requieren revision:'
    $summary | Where-Object {$_.Estado -ne 'serviceOperational'} | Format-Table -AutoSize
    return
}

$issues = @(Get-GraphPages 'https://graph.microsoft.com/v1.0/admin/serviceAnnouncement/issues?$filter=isResolved%20eq%20false' |
    Where-Object {$_.isResolved -eq $false})
Write-Host "Problemas no resueltos devueltos: $($issues.Count)"
$summary = @(foreach ($issue in $issues) {
    [PSCustomObject]@{Servicio=$issue.service; Tipo=$issue.classification; Estado=$issue.status}
})
$summary | Group-Object Servicio,Tipo | Select-Object Name,Count | Format-Table -AutoSize
Write-Host 'Solo resumen. No se muestran identificadores, titulos, reportes ni detalles privados.'
