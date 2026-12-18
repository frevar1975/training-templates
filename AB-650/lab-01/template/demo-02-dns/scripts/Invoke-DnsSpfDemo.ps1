#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')]
    [string]$TenantDomain,
    [ValidateSet('Inspect','Simulate')]
    [string]$Stage = 'Simulate'
)
$ErrorActionPreference = 'Stop'

if ($Stage -eq 'Inspect') {
    try {
        Write-Host 'MX (DNS real, solo lectura):'
        $mx = @(Resolve-DnsName -Name $TenantDomain -Type MX -DnsOnly -ErrorAction Stop |
            Where-Object {$_.Type -eq 'MX'})
        if (!$mx.Count) { Write-Warning 'No se recibieron registros MX.' }
        $mx | Select-Object Name,NameExchange,Preference | Format-Table -AutoSize
    } catch {
        Write-Warning 'No se pudo completar la consulta MX. Comprueba nombre, red y resolucion DNS.'
    }
    try {
        Write-Host 'SPF (DNS real, solo lectura):'
        $spf = @(Resolve-DnsName -Name $TenantDomain -Type TXT -DnsOnly -ErrorAction Stop |
            Where-Object {$_.Type -eq 'TXT'} |
            ForEach-Object {$_.Strings -join ''} |
            Where-Object {$_ -match '^v=spf1(\s|$)'})
        if (!$spf.Count) { Write-Warning 'No se encontraron respuestas SPF en la consulta TXT.' }
        $spf | ForEach-Object { Write-Host $_ }
    } catch {
        Write-Warning 'No se pudo completar la consulta TXT. No implica que el registro no exista.'
    }
    return
}

Write-Host 'Caso ficticio: Microsoft 365 como unico emisor autorizado.'
$dnsDemo = @(
    [PSCustomObject]@{ Host="@"; Tipo="TXT"; Valor="MS=ms00000000" }
    [PSCustomObject]@{ Host="@"; Tipo="MX"; Valor="mail.empresa.example" }
    [PSCustomObject]@{ Host="@"; Tipo="TXT"; Valor="v=spf1 -all" }
    [PSCustomObject]@{ Host="autodiscover"; Tipo="CNAME"; Valor="autodiscover.outlook.com" }
)
function Test-AB650SPF {
    param($Registros)

    $spf = @($Registros | Where-Object {
        $_.Host -eq "@" -and $_.Tipo -eq "TXT" -and
        $_.Valor -match "^v=spf1(\s|$)"
    })

    $esperado = "v=spf1 include:spf.protection.outlook.com -all"

    if ($spf.Count -ne 1) {
        Write-Host "[ERROR] Cantidad incorrecta de registros SPF" -ForegroundColor Red
    } elseif ($spf[0].Valor -eq $esperado) {
        Write-Host "[CONFORME] SPF cumple la politica de ejemplo" -ForegroundColor Green
    } else {
        Write-Host "[NO CONFORME] SPF no cumple la politica de ejemplo" -ForegroundColor Red
    }
}

$dnsDemo | Format-Table -AutoSize
$spfDemo = $dnsDemo | Where-Object {
    $_.Host -eq '@' -and $_.Tipo -eq 'TXT' -and $_.Valor -match '^v=spf1(\s|$)'
}

Write-Host '1. Detectar:'
Test-AB650SPF -Registros $dnsDemo
Write-Host '2. Remediar en memoria y validar:'
$spfDemo.Valor = 'v=spf1 include:spf.protection.outlook.com -all'
$dnsDemo | Format-Table -AutoSize
Test-AB650SPF -Registros $dnsDemo
Write-Host '3. Reiniciar escenario ficticio:'
$spfDemo.Valor = 'v=spf1 -all'
Test-AB650SPF -Registros $dnsDemo
Write-Host '[OK] Ciclo simulado. Ningun registro DNS real fue modificado.'
