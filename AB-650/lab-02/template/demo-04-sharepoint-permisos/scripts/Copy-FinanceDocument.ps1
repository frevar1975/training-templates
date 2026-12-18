# Copy only the sample document from Lab 0, never overwrite the destination.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [string]$Admin
)
$ErrorActionPreference = 'Stop'
$ctx = Get-MgContext
if (!$ctx -or $ctx.Account -ne $Admin -or $Admin.Split('@')[-1] -ne $Tenant -or
    'Sites.ReadWrite.All' -notin $ctx.Scopes) {
    throw 'Connect Graph with the lab administrator and Sites.ReadWrite.All first.'
}
$prefix = $Tenant.Split('.')[0]
$siteName = 'AB650-Finance-Review'
$siteUrl = "https://$prefix.sharepoint.com/sites/$siteName"
$base = 'https://graph.microsoft.com/v1.0'
$name = 'Contoso_Finance_Policy.docx'
$sourcePath = "A365Lab/documents/finance/$name"
$srcSite = Invoke-MgGraphRequest -Method GET -Uri "$base/sites/root" -ErrorAction Stop
if ($srcSite.webUrl.TrimEnd('/') -ne "https://$prefix.sharepoint.com") { throw 'Unexpected source tenant.' }
$srcDrive = Invoke-MgGraphRequest -Method GET -Uri "$base/sites/root/drive" -ErrorAction Stop
$src = Invoke-MgGraphRequest -Method GET -Uri "$base/drives/$($srcDrive.id)/root:/$sourcePath" -ErrorAction Stop
if (!$src.id -or $src.name -ne $name -or $null -eq $src.file -or $src.size -le 0) { throw 'Invalid sample source.' }
$dstSite = Invoke-MgGraphRequest -Method GET -Uri "$base/sites/$($prefix).sharepoint.com:/sites/$siteName" -ErrorAction Stop
if ($dstSite.webUrl.TrimEnd('/') -ne $siteUrl -or $dstSite.displayName -ne $siteName) { throw 'Unexpected destination site.' }
$dstDrive = Invoke-MgGraphRequest -Method GET -Uri "$base/sites/$($dstSite.id)/drive" -ErrorAction Stop
if (!$dstDrive.id) { throw 'Destination library not found.' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Get-DocumentHash([string]$Path) {
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $entry = $zip.GetEntry('word/document.xml')
        if (!$entry) { throw 'Invalid Word document.' }
        $stream = $entry.Open()
        try { return (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
        finally { $stream.Dispose() }
    } finally { $zip.Dispose() }
}
$tmp = Join-Path $env:TEMP ('AB650-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp -ErrorAction Stop | Out-Null
try {
    $localPath = Join-Path $tmp $name
    $remotePath = Join-Path $tmp 'remote.docx'
    Invoke-MgGraphRequest -Method GET -Uri "$base/drives/$($srcDrive.id)/items/$($src.id)/content" -OutputFilePath $localPath -ErrorAction Stop
    $local = Get-Item -LiteralPath $localPath -ErrorAction Stop
    if ($local.Length -ne $src.size) { throw 'Source download length mismatch.' }
    $localHash = Get-DocumentHash $localPath
    $items = @()
    $next = "$base/drives/$($dstDrive.id)/root/children"
    do {
        $page = Invoke-MgGraphRequest -Method GET -Uri $next -ErrorAction Stop
        $items += $page.value
        $next = $page.'@odata.nextLink'
    } while ($next)
    $existing = @($items | Where-Object { $_.name -eq $name })
    if ($existing.Count -eq 0) {
        if ((Read-Host 'Copy the fictional Lab 0 document into the dedicated site (YES)') -ne 'YES') { throw 'Canceled.' }
        $encoded = [Uri]::EscapeDataString($name)
        $uri = "$base/drives/$($dstDrive.id)/root:/$($encoded):/content?@microsoft.graph.conflictBehavior=fail"
        Invoke-MgGraphRequest -Method PUT -Uri $uri -InputFilePath $localPath -ContentType 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' -ErrorAction Stop | Out-Null
    } elseif ($existing.Count -eq 1 -and $null -ne $existing[0].file) {
        Write-Host '[INFO] Existing destination preserved. Checking main document XML.'
    } else { throw 'Ambiguous destination or name conflict. No overwrite.' }
    $dst = Invoke-MgGraphRequest -Method GET -Uri "$base/drives/$($dstDrive.id)/root:/$name" -ErrorAction Stop
    if (!$dst.id -or $dst.name -ne $name -or $null -eq $dst.file -or $dst.size -le 0) { throw 'Destination document not verified.' }
    Invoke-MgGraphRequest -Method GET -Uri "$base/drives/$($dstDrive.id)/items/$($dst.id)/content" -OutputFilePath $remotePath -ErrorAction Stop
    $remote = Get-Item -LiteralPath $remotePath -ErrorAction Stop
    if ($remote.Length -ne $dst.size) { throw 'Destination download length mismatch.' }
    $match = ($localHash -eq (Get-DocumentHash $remotePath))
    if (!$match) { throw 'Main Word XML differs; review manually. No overwrite performed.' }
    [PSCustomObject]@{
        Archivo = $dst.name
        BytesOriginal = $local.Length
        BytesRemoto = $remote.Length
        XMLPrincipalIdentico = $match
        URL = $dst.webUrl
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
