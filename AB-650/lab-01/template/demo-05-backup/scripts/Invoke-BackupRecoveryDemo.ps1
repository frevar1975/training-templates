#Requires -Version 5.1
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

# Simulation only: no Graph, Azure, SharePoint or Microsoft 365 Backup API.
$runId = [Guid]::NewGuid().ToString('N')
$demoRoot = Join-Path $env:LOCALAPPDATA "AB650\BackupDemo\$runId"
$production = Join-Path $demoRoot 'Produccion'
$backup = Join-Path $demoRoot 'Backup'
if (Test-Path -LiteralPath $demoRoot) { throw 'La carpeta de ejecucion ya existe.' }

New-Item -ItemType Directory -Path $production,$backup -Force -ErrorAction Stop | Out-Null
$finance = Join-Path $production 'Finanzas.txt'
$inventory = Join-Path $production 'Inventario.txt'
$financeBackup = Join-Path $backup 'Finanzas.txt'
$inventoryBackup = Join-Path $backup 'Inventario.txt'
'Presupuesto=100000' | Set-Content -LiteralPath $finance -ErrorAction Stop
'Inventario=150' | Set-Content -LiteralPath $inventory -ErrorAction Stop
$restorePoint = [DateTime]::UtcNow
Copy-Item -LiteralPath $finance -Destination $financeBackup -ErrorAction Stop
Copy-Item -LiteralPath $inventory -Destination $inventoryBackup -ErrorAction Stop
$hashBackup = (Get-FileHash -LiteralPath $financeBackup -Algorithm SHA256).Hash
$hashInventoryBackup = (Get-FileHash -LiteralPath $inventoryBackup -Algorithm SHA256).Hash

Write-Host "Punto de recuperacion SIMULADO (UTC): $($restorePoint.ToString('o'))"
Write-Host "Carpeta aislada: $demoRoot"
Write-Host '1. Preparar datos ficticios:'
Get-ChildItem -LiteralPath $backup -File | Select-Object Name,Length | Format-Table -AutoSize

Write-Host '2. Incidente simulado: Finanzas incorrecto; Inventario actualizado legitimamente.'
'Presupuesto=0' | Set-Content -LiteralPath $finance -ErrorAction Stop
'Inventario=180' | Set-Content -LiteralPath $inventory -ErrorAction Stop
$hashInventoryAfterUpdate = (Get-FileHash -LiteralPath $inventory -Algorithm SHA256).Hash
$hashFinanceBefore = (Get-FileHash -LiteralPath $finance -Algorithm SHA256).Hash
if ($hashFinanceBefore -eq $hashBackup -or $hashInventoryAfterUpdate -eq $hashInventoryBackup) {
    throw 'No se confirmaron las dos modificaciones ficticias.'
}

@(
    [PSCustomObject]@{Archivo='Finanzas.txt'; Backup=(Get-Content -LiteralPath $financeBackup -Raw).Trim(); Produccion=(Get-Content -LiteralPath $finance -Raw).Trim()}
    [PSCustomObject]@{Archivo='Inventario.txt'; Backup=(Get-Content -LiteralPath $inventoryBackup -Raw).Trim(); Produccion=(Get-Content -LiteralPath $inventory -Raw).Trim()}
) | Format-Table -AutoSize

Write-Host '3. Recuperacion granular simulada: restaurar SOLAMENTE Finanzas.txt.'
Copy-Item -LiteralPath $financeBackup -Destination $finance -Force -ErrorAction Stop

Write-Host '4. Validar integridad y preservar la modificacion legitima.'
$financeRecovered = ((Get-FileHash -LiteralPath $finance -Algorithm SHA256).Hash -eq $hashBackup)
$inventoryPreserved = ((Get-FileHash -LiteralPath $inventory -Algorithm SHA256).Hash -eq $hashInventoryAfterUpdate)
$backupPreserved = ((Get-FileHash -LiteralPath $financeBackup -Algorithm SHA256).Hash -eq $hashBackup -and
    (Get-FileHash -LiteralPath $inventoryBackup -Algorithm SHA256).Hash -eq $hashInventoryBackup)
[PSCustomObject]@{
    FinanzasRecuperado = $financeRecovered
    InventarioConservado = $inventoryPreserved
    CopiasLocalesIntactas = $backupPreserved
    CarpetaEjecucion = $demoRoot
} | Format-List
if (!$financeRecovered -or !$inventoryPreserved -or !$backupPreserved) {
    throw 'Validacion fallida. Revisa la carpeta aislada sin modificar otros archivos.'
}
Write-Host '[OK] Simulacion local validada. No se activo ni ejecuto Microsoft 365 Backup.' -ForegroundColor Green
Write-Host 'Para repetir, ejecuta nuevamente el script; se creara una carpeta nueva. No se borran archivos anteriores.'
