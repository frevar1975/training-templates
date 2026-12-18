#Requires -Version 5.1
[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')]
    [string]$TenantDomain,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Check','Enable','Prepare','Search')]
    [string]$Stage,
    [string]$AdminUpn,
    [ValidatePattern('^AB650-Audit-[0-9]{8}-[0-9]{6}-[a-fA-F0-9]{8}\.txt$')]
    [string]$AuditFile
)
$ErrorActionPreference = 'Stop'
$stateFolder = Join-Path $env:LOCALAPPDATA 'AB650\Audit'
$pattern = '^AB650-Audit-[0-9]{8}-[0-9]{6}-[a-fA-F0-9]{8}\.txt$'

function Connect-AuditExchange {
    if (!$AdminUpn) {
        $AdminUpn = Read-Host "UPN autorizado de $TenantDomain"
    }
    if ($AdminUpn -notmatch '^[^@\s]+@[^@\s]+$' -or ($AdminUpn.Split('@')[-1] -ne $TenantDomain)) {
        throw 'El UPN debe pertenecer al dominio indicado. Usa el dominio del usuario autorizado.'
    }
    Import-Module ExchangeOnlineManagement -ErrorAction Stop
    Connect-ExchangeOnline -UserPrincipalName $AdminUpn -ShowBanner:$false -ErrorAction Stop
    $connection = @(Get-ConnectionInformation | Where-Object {
        $_.UserPrincipalName -eq $AdminUpn -and $_.State -eq 'Connected'
    })
    if (!$connection.Count) { throw 'No se pudo confirmar la conexion autorizada de Exchange Online.' }
}

if ($Stage -eq 'Check' -or $Stage -eq 'Enable') {
    Connect-AuditExchange
    $config = Get-AdminAuditLogConfig -ErrorAction Stop
    if ($null -eq $config.UnifiedAuditLogIngestionEnabled) { throw 'No se pudo obtener el estado de auditoria.' }
    $config | Select-Object UnifiedAuditLogIngestionEnabled
    if ($Stage -eq 'Enable') {
        if ($config.UnifiedAuditLogIngestionEnabled) {
            Write-Host '[OK] Ya estaba habilitada. No se hicieron cambios.' -ForegroundColor Green
        } elseif ($PSCmdlet.ShouldProcess($TenantDomain, 'Habilitar auditoria')) {
            Set-AdminAuditLogConfig -UnifiedAuditLogIngestionEnabled $true -Confirm:$false -ErrorAction Stop
            Write-Host '[SOLICITADO] Habilitacion. Ejecuta Check mas tarde para confirmar.'
        }
    }
    return
}

if ($Stage -eq 'Prepare') {
    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    Connect-MgGraph -TenantId $TenantDomain -Scopes 'Sites.Read.All','Files.ReadWrite.All' -ContextScope Process -NoWelcome -ErrorAction Stop
    $context = Get-MgContext
    if (!$context -or !$context.TenantId -or $context.AuthType -ne 'Delegated') {
        throw 'No se pudo confirmar la sesion delegada de Microsoft Graph.'
    }
    $drive = Invoke-MgGraphRequest -Method GET -Uri 'https://graph.microsoft.com/v1.0/sites/root/drive'
    if (!$drive.id) { throw 'No se pudo identificar la biblioteca predeterminada.' }
    $finance = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/v1.0/drives/$($drive.id)/root:/A365Lab/documents/finance"
    if (!$finance.id -or $null -eq $finance.folder) { throw 'La carpeta de prueba no existe. Completa la demo 00.4.' }

    $auditStart = [DateTime]::UtcNow
    $stamp = $auditStart.ToString('yyyyMMdd-HHmmss')
    $suffix = [Guid]::NewGuid().ToString('N').Substring(0,8)
    $name = "AB650-Audit-$stamp-$suffix.txt"
    if (!$PSCmdlet.ShouldProcess("$($finance.webUrl)/$name", 'Cargar archivo ficticio')) { return }

    New-Item -ItemType Directory -Path $stateFolder -Force | Out-Null
    $temp = Join-Path $env:TEMP $name
    $statePath = Join-Path $stateFolder "$name.json"
    try {
        @('AB-650 - Microsoft Purview','Documento ficticio de auditoria.',"Fecha UTC: $($auditStart.ToString('o'))") |
            Set-Content -LiteralPath $temp -Encoding UTF8
        $upload = "https://graph.microsoft.com/v1.0/drives/$($drive.id)/items/$($finance.id):/${name}:/content?@microsoft.graph.conflictBehavior=fail"
        $request = @{
            Method = 'PUT'
            Uri = $upload
            InputFilePath = $temp
            ContentType = 'text/plain'
            ErrorAction = 'Stop'
        }
        $item = Invoke-MgGraphRequest @request
        if (!$item.id -or $item.name -ne $name -or !$item.webUrl) {
            throw 'No se pudo confirmar la carga del archivo de prueba.'
        }
        [PSCustomObject]@{
            Tenant = $TenantDomain
            Archivo = $name
            FechaUTC = $auditStart.ToString('o')
            URL = $item.webUrl
            Actor = $context.Account
        } | ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
        Write-Host '[OK] Archivo creado; evidencia de auditoria aun no verificada.' -ForegroundColor Green
        Write-Host "Referencia local: $statePath"
        [PSCustomObject]@{ Archivo=$name; URL=$item.webUrl; FechaUTC=$auditStart }
    } finally {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
    return
}

if (!(Test-Path -LiteralPath $stateFolder -PathType Container)) { throw 'Ejecuta Prepare primero.' }
$state = $null
$refs = @(Get-ChildItem -LiteralPath $stateFolder -Filter 'AB650-Audit-*.txt.json' -File |
    Sort-Object LastWriteTimeUtc -Descending)
foreach ($ref in $refs) {
    try {
        $candidate = Get-Content -LiteralPath $ref.FullName -Raw | ConvertFrom-Json
    } catch { continue }
    if ($candidate.Tenant -ne $TenantDomain -or $candidate.Archivo -notmatch $pattern) { continue }
    if ($ref.Name -ne "$($candidate.Archivo).json") { continue }
    if ($AuditFile -and $candidate.Archivo -ne $AuditFile) { continue }
    $state = $candidate
    break
}
if (!$state) { throw 'No se encontro una referencia de prueba para este tenant y archivo.' }
$start = ([DateTimeOffset]$state.FechaUTC).UtcDateTime
$targetUri = [uri]$state.URL
if (!$targetUri.IsAbsoluteUri -or $targetUri.Scheme -ne 'https' -or
    [uri]::UnescapeDataString($targetUri.AbsolutePath) -notlike "*/A365Lab/documents/finance/$($state.Archivo)") {
    throw 'La referencia no corresponde a la carpeta de prueba.'
}
Connect-AuditExchange
$params = @{
    StartDate = $start.AddMinutes(-5)
    EndDate = [DateTime]::UtcNow
    Operations = 'FileUploaded'
    FreeText = $state.Archivo
    ResultSize = 5000
    ErrorAction = 'Stop'
}
$records = @(Search-UnifiedAuditLog @params)
$expectedUrl = [uri]::UnescapeDataString($targetUri.AbsoluteUri)
$evidence = @(foreach ($record in $records) {
    $data = $record.AuditData | ConvertFrom-Json
    if ($data.Operation -eq 'FileUploaded' -and $data.SourceFileName -eq $state.Archivo -and
        $data.ObjectId -and [uri]::UnescapeDataString([string]$data.ObjectId) -eq $expectedUrl) {
        [PSCustomObject]@{
            FechaUTC = $data.CreationTime
            Usuario = $data.UserId
            Operacion = $data.Operation
            Servicio = $data.Workload
            Archivo = $data.SourceFileName
        }
    }
})
if (!$evidence.Count) {
    Write-Host '[PENDIENTE] Sin evidencia exacta. Reintenta tras la ingesta o valida el nombre y URL en Purview.' -ForegroundColor Yellow
    Write-Host "Archivo: $($state.Archivo)"
} else {
    Write-Host '[OK] Evidencia de auditoria localizada.' -ForegroundColor Green
    $evidence | Format-Table -AutoSize
}
