#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Demo,
    [switch]$Simulacion,
    [switch]$Instalar,
    [switch]$Listar
)

$ErrorActionPreference = 'Stop'
$auth = 'Microsoft.Graph.Authentication'
$users = 'Microsoft.Graph.Users'
$actions = 'Microsoft.Graph.Users.Actions'
$directory = 'Microsoft.Graph.Identity.DirectoryManagement'
$groups = 'Microsoft.Graph.Groups'
$governance = 'Microsoft.Graph.Identity.Governance'
$exchange = 'ExchangeOnlineManagement'
$teams = 'MicrosoftTeams'
$spo = 'Microsoft.Online.SharePoint.PowerShell'

$demos = @{
    '00.01' = @($auth, $users, $directory, $actions)
    '00.02' = @($auth, $users, $actions, $directory, $groups)
    '00.03' = @($auth, $users, $directory, $governance)
    '00.04' = @($auth, $users)
    '00.05' = @($exchange, $auth)
    '01.01' = @($auth, $directory)
    '01.02' = @()
    '01.03' = @($auth, $users, $groups, $directory)
    '01.04' = @($auth)
    '01.05' = @()
    '02.01' = @($exchange)
    '02.02' = @($teams)
    '02.03' = @($teams)
    '02.04' = @($spo, $auth)
    '02.05' = @($spo, $auth)
    '03.01' = @($auth)
    '03.02' = @($auth)
    '03.03' = @($exchange, $auth)
    '03.04' = @($auth)
    '03.05' = @($auth)
}

$titles = @{
    '00.01' = 'Diagnostico y licencias'; '00.02' = 'Usuarios y grupos'; '00.03' = 'Roles administrativos'
    '00.04' = 'SharePoint Online'; '00.05' = 'Auditoria con Purview'
    '01.01' = 'Configuracion organizacional'; '01.02' = 'Dominios y DNS'; '01.03' = 'Licencias por grupos'
    '01.04' = 'Service Health y conectividad'; '01.05' = 'Backup y recuperacion'
    '02.01' = 'Buzones compartidos'; '02.02' = 'Teams y canales privados'; '02.03' = 'Copilot en reuniones'
    '02.04' = 'SharePoint y permisos excesivos'; '02.05' = 'Descubrimiento de Copilot'
    '03.01' = 'Alta masiva de identidades'; '03.02' = 'Grupos de seguridad y errores'
    '03.03' = 'Contactos externos e invitados B2B'; '03.04' = 'Unidades administrativas y Helpdesk'
    '03.05' = 'PIM y acceso temporal'
}
function Show-DemoMenu {
    Write-Host ''
    Write-Host 'AB-650 | Validacion de requisitos locales v2.0.1' -ForegroundColor Cyan
    foreach ($key in ($demos.Keys | Sort-Object)) {
        Write-Host ('  {0}  {1}' -f $key, $titles[$key])
    }
    Write-Host '  Todos  Validar todos los modulos (una vez por modulo)'
    Write-Host '  0      Salir'
    Write-Host 'Ejemplo: 02.1 o 02.01. Para instalar faltantes, agrega -Instalar.'
}
function ConvertTo-DemoId {
    param([string]$Value)
    $value = $Value.Trim()
    if ($value -match '^(todos?|all|ab-650)$') { return 'Todos' }
    if ($value -match '^(\d{1,2})[.\-](\d{1,2})$') {
        return ('{0:D2}.{1:D2}' -f [int]$Matches[1], [int]$Matches[2])
    }
    return $value
}
if ($Listar) { Show-DemoMenu; exit 0 }
if ([string]::IsNullOrWhiteSpace($Demo)) {
    Show-DemoMenu
    do {
        $Demo = ConvertTo-DemoId (Read-Host 'Selecciona una demo')
        if ($Demo -in @('0','salir')) { exit 0 }
        if ($Demo -ne 'Todos' -and -not $demos.ContainsKey($Demo)) {
            Write-Host '[AVISO] Demo no valida. Elige un codigo del menu, Todos o 0.' -ForegroundColor Yellow
        }
    } until ($Demo -eq 'Todos' -or $demos.ContainsKey($Demo))
} else {
    $Demo = ConvertTo-DemoId $Demo
    if ($Demo -in @('0','salir')) { exit 0 }
    if ($Demo -ne 'Todos' -and -not $demos.ContainsKey($Demo)) {
        Write-Host "[ERROR] Demo desconocida: $Demo. Usa -Listar para ver las opciones." -ForegroundColor Red
        exit 2
    }
}
if ($Simulacion -and $Demo -ne '01.02') {
    Write-Host '[ERROR] -Simulacion solo aplica a la demo DNS 01.02.' -ForegroundColor Red
    exit 2
}
if ($PSVersionTable.PSEdition -ne 'Desktop' -or -not [Environment]::Is64BitProcess) {
    Write-Host '[ERROR] La guia requiere Windows PowerShell 5.1 de 64 bits.' -ForegroundColor Red
    Write-Host 'Abre powershell.exe -NoProfile (no pwsh.exe) y repite el comando.'
    exit 2
}
Write-Host "[OK] Windows PowerShell $($PSVersionTable.PSVersion) x64" -ForegroundColor Green

# Keep the worker processes on Windows PowerShell 5.1 module paths.
# Only known PowerShell 7 locations are excluded; custom paths are retained.
function Get-DesktopModulePath {
    $documents = [Environment]::GetFolderPath('MyDocuments')
    $coreUserPaths = @()
    foreach ($folder in @($documents, (Join-Path $HOME 'Documents'))) {
        if ($folder) {
            $coreUserPaths += (Join-Path $folder 'PowerShell\Modules').TrimEnd('\')
        }
    }
    $coreInstallPatterns = @()
    foreach ($folder in @($env:ProgramFiles, ([Environment]::GetEnvironmentVariable('ProgramFiles(x86)')))) {
        if ($folder) {
            $root = Join-Path $folder 'PowerShell'
            $coreInstallPatterns += ('^' + [regex]::Escape($root) + '(?:\\[^\\]+)?\\Modules(?:\\|$)')
        }
    }
    $kept = @()
    $excluded = @()
    foreach ($entry in ($env:PSModulePath -split ';')) {
        $path = $entry.Trim().Trim('"').TrimEnd('\')
        if (-not $path) { continue }
        $isCore = (($coreUserPaths -contains $path) -or
            ($path -match '\\WindowsApps\\Microsoft\.PowerShell(?:Preview)?_[^\\]+\\Modules(?:\\|$)'))
        foreach ($pattern in $coreInstallPatterns) {
            if ($path -match $pattern) { $isCore = $true; break }
        }
        if ($isCore) { $excluded += $path }
        elseif ($kept -notcontains $path) { $kept += $path }
    }
    $defaults = @()
    if ($documents) { $defaults += (Join-Path $documents 'WindowsPowerShell\Modules') }
    if ($env:ProgramFiles) { $defaults += (Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules') }
    $defaults += (Join-Path $PSHOME 'Modules')
    foreach ($path in $defaults) {
        if (($kept -notcontains $path) -and (Test-Path -LiteralPath $path -PathType Container)) {
            $kept += $path
        }
    }
    [pscustomobject]@{
        Value = $kept -join ';'
        Excluded = @($excluded | Select-Object -Unique)
    }
}
$desktopModulePath = Get-DesktopModulePath
if ($desktopModulePath.Excluded.Count) {
    Write-Host '[RUTAS] Se aislaron rutas de PowerShell 7 para los procesos de validacion.' -ForegroundColor Yellow
    foreach ($path in $desktopModulePath.Excluded) { Write-Host "  Excluida solo del proceso de laboratorio: $path" }
    Write-Host '  Las rutas personalizadas de Windows PowerShell se conservan.'
}
function Start-DesktopValidationJob {
    param([scriptblock]$ScriptBlock, [object[]]$ArgumentList)
    $originalPath = $env:PSModulePath
    try {
        # The new worker inherits these paths before any module autoloading.
        $env:PSModulePath = $desktopModulePath.Value
        Start-Job -ArgumentList ($ArgumentList + @($desktopModulePath.Value)) -ScriptBlock $ScriptBlock
    } finally {
        # Do not change the calling console or persistent Windows settings.
        $env:PSModulePath = $originalPath
    }
}

if ($Demo -eq 'Todos') {
    $required = @($demos.Values | ForEach-Object { $_ } | Sort-Object -Unique)
} else {
    $required = @($demos[$Demo])
}
$failed = $false
if ($required.Count) {
    try {
        $release = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -Name Release).Release
        if ($release -lt 461808) { throw 'Version de .NET Framework insuficiente.' }
        Write-Host '[OK] .NET Framework 4.7.2 o posterior' -ForegroundColor Green
    } catch {
        Write-Host "[ERROR] .NET Framework: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host 'Instala .NET Framework 4.7.2 o posterior antes de ejecutar las demos.'
        exit 1
    }
}
$localCommands = @()
if (($Demo -in @('01.02','Todos')) -and -not $Simulacion) { $localCommands += 'Resolve-DnsName' }
if ($Demo -in @('01.04','Todos')) { $localCommands += 'Test-NetConnection' }
foreach ($command in $localCommands) {
    if (Get-Command $command -ErrorAction SilentlyContinue) {
        Write-Host "[OK] $command" -ForegroundColor Green
    } else {
        $failed = $true
        Write-Host "[ERROR] $command no disponible. Revisa los componentes de red de Windows." -ForegroundColor Red
    }
}

$checks = @{
    'Microsoft.Graph.Authentication' = @('Connect-MgGraph', 'Invoke-MgGraphRequest')
    'Microsoft.Graph.Users' = @('Get-MgUser')
    'Microsoft.Graph.Users.Actions' = @('Set-MgUserLicense')
    'Microsoft.Graph.Groups' = @('Get-MgGroup')
    'Microsoft.Graph.Identity.DirectoryManagement' = @('Get-MgOrganization', 'Get-MgSubscribedSku')
    'Microsoft.Graph.Identity.Governance' = @('Get-MgRoleManagementDirectoryRoleAssignment')
    ExchangeOnlineManagement = @('Connect-ExchangeOnline', 'Get-ConnectionInformation')
    MicrosoftTeams = @('Connect-MicrosoftTeams')
    'Microsoft.Online.SharePoint.PowerShell' = @('Connect-SPOService', 'Get-SPOSite')
}
if ($Demo -in @('02.02','Todos')) { $checks[$teams] += @('Get-TeamChannel', 'Add-TeamChannelUser', 'Remove-TeamChannelUser') }
if ($Demo -in @('02.03','Todos')) { $checks[$teams] += @('Get-CsTeamsMeetingPolicy', 'Grant-CsTeamsMeetingPolicy') }
if ($Demo -in @('02.04','Todos')) { $checks[$spo] += @('Get-SPOUser', 'Set-SPOSiteGroup') }

$graphModules = @($required | Where-Object { $_ -like 'Microsoft.Graph.*' })
$services = @()
if ($graphModules.Count) {
    $services += @{ Names = $graphModules; Minimum = '2.41.2'; Exact = $true }
}
foreach ($name in @($required | Where-Object { $_ -notlike 'Microsoft.Graph.*' })) {
    $minimum = switch ($name) {
        $exchange { '3.11.1' }
        $teams { '8.1.0' }
        $spo { '16.0.0' }
    }
    $services += @{ Names = @($name); Minimum = $minimum; Exact = $false }
}



function Get-ServiceResults {
    param([hashtable]$Service, [hashtable]$Checks)
    $job = $null
    try {
        $job = Start-DesktopValidationJob -ArgumentList @($Service, $Checks) -ScriptBlock {
            param($service, $checks, [string]$cleanModulePath)
            $env:PSModulePath = $cleanModulePath
            $ErrorActionPreference = 'Stop'
            foreach ($name in $service.Names) {
                $installed = @(Get-Module -ListAvailable -Name $name | Sort-Object Version -Descending)
                $available = if ($installed.Count) { ($installed.Version | Select-Object -Unique) -join ', ' } else { 'ninguna' }
                $eligible = @($installed | Where-Object {
                    if ($service.Exact) { $_.Version -eq [version]$service.Minimum }
                    else { $_.Version -ge [version]$service.Minimum }
                })
                if (-not $eligible.Count) {
                    $state = if ($installed.Count) { 'VERSION' } else { 'FALTANTE' }
                    [pscustomobject]@{ Name = $name; State = $state; Detail = "Versiones visibles: $available"; Version = ''; Path = '' }
                    continue
                }
                try {
                    $versionArgs = if ($service.Exact) {
                        @{ RequiredVersion = $service.Minimum }
                    } else {
                        @{ MinimumVersion = $service.Minimum }
                    }
                    $module = Import-Module -Name $name @versionArgs -PassThru -ErrorAction Stop |
                        Where-Object Name -eq $name | Select-Object -First 1
                    if (-not $module) { throw 'La importacion no devolvio el modulo esperado.' }
                    foreach ($cmd in $checks[$name]) {
                        $null = Get-Command ($name + '\' + $cmd) -ErrorAction Stop
                    }
                    if ($name -eq 'Microsoft.Online.SharePoint.PowerShell' -and
                        -not (Get-Command Connect-SPOService).Parameters.ContainsKey('UseSystemBrowser')) {
                        throw 'Connect-SPOService no admite UseSystemBrowser. Actualiza el modulo de SharePoint Online.'
                    }
                    [pscustomobject]@{ Name = $name; State = 'OK'; Detail = ''; Version = $module.Version.ToString(); Path = $module.Path }
                } catch {
                    [pscustomobject]@{ Name = $name; State = 'IMPORTACION'; Detail = $_.Exception.Message; Version = ''; Path = $eligible[0].Path }
                }
            }
        }
        if (-not (Wait-Job $job -Timeout 180)) { throw 'Tiempo agotado (180 segundos).' }
        $results = @(Receive-Job $job -ErrorAction Stop)
        if ($results.Count -ne $Service.Names.Count) { throw 'La validacion devolvio resultados incompletos.' }
        return $results
    } catch {
        foreach ($name in $Service.Names) {
            [pscustomobject]@{ Name = $name; State = 'VALIDACION'; Detail = $_.Exception.Message; Version = ''; Path = '' }
        }
    } finally {
        if ($job) { Remove-Job $job -Force -ErrorAction SilentlyContinue }
    }
}
function Show-ModuleResult {
    param($Result, [hashtable]$Service)
    $name = $Result.Name
    $versionParam = if ($Service.Exact -or $name -ne $spo) { '-RequiredVersion' } else { '-MinimumVersion' }
    switch ($Result.State) {
        'OK' {
            Write-Host "[OK] $name $($Result.Version)" -ForegroundColor Green
        }
        { $_ -in @('FALTANTE','VERSION') } {
            $expect = if ($Service.Exact) { "exacta $($Service.Minimum)" } else { "minima $($Service.Minimum)" }
            Write-Host "[$($Result.State)] $name (version $expect). $($Result.Detail)" -ForegroundColor Yellow
            Write-Host "  Solucion: Install-Module -Name $name $versionParam $($Service.Minimum) -Repository PSGallery -Scope CurrentUser -Force"
        Write-Host '  Si ya lo instalaste en pwsh, comprueba PSModulePath desde Windows PowerShell 5.1.'
        }
        default {
            Write-Host "[ERROR] $name ($($Result.State)): $($Result.Detail)" -ForegroundColor Red
            if ($Result.Path) { Write-Host "  Ruta: $($Result.Path)" }
            Write-Host '  Abre powershell.exe -NoProfile y comprueba la importacion; no elimines modulos del sistema.'
        }
    }
}
function Install-MissingModule {
    param([string]$Name,[hashtable]$Service)
    $job = $null
    $exactInstall = $Service.Exact -or $Name -ne $spo
    try {
        Write-Host "[INSTALANDO] $Name ($($Service.Minimum)) para CurrentUser..." -ForegroundColor Cyan
        $job = Start-DesktopValidationJob -ArgumentList @($Name, $Service.Minimum, $exactInstall) -ScriptBlock {
            param($name,$minimum,$exact,[string]$cleanModulePath)
            $env:PSModulePath = $cleanModulePath
            $ErrorActionPreference = 'Stop'
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
                # A previous dependency install may already have made this module available.
                $present = @(Get-Module -ListAvailable -Name $name | Where-Object {
                    if ($name -like 'Microsoft.Graph.*') { $_.Version -eq [version]$minimum }
                    else { $_.Version -ge [version]$minimum }
                })
                if ($present.Count) {
                    [pscustomobject]@{ Ok = $true; Detail = 'Ya disponible por otra instalacion; se omite descarga.' }
                    return
                }
                Import-Module PowerShellGet -ErrorAction Stop
                $gallery = Get-PSRepository -Name PSGallery -ErrorAction Stop
                $source = [uri]$gallery.SourceLocation
                if ($source.Scheme -ne 'https' -or $source.Host -notin @('www.powershellgallery.com','powershellgallery.com')) {
                    throw "La fuente PSGallery no coincide con la galeria oficial: $($gallery.SourceLocation)"
                }
                $provider = @(Get-PackageProvider -Name NuGet -ListAvailable -ErrorAction SilentlyContinue |
                    Where-Object { $_.Version -ge [version]'2.8.5.201' })
                if (-not $provider.Count) {
                    $null = Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force -ErrorAction Stop
                }
                $argsToInstall = @{
                    Name = $name; Scope = 'CurrentUser'; Repository = 'PSGallery'
                    Force = $true; AllowClobber = $true; ErrorAction = 'Stop'
                }
                if ($exact) { $argsToInstall.RequiredVersion = $minimum }
                else { $argsToInstall.MinimumVersion = $minimum }
                Install-Module @argsToInstall
                [pscustomobject]@{ Ok = $true; Detail = 'Instalacion finalizada. Pendiente de revalidacion.' }
            } catch {
                [pscustomobject]@{ Ok = $false; Detail = $_.Exception.Message }
            }
        }
        if (-not (Wait-Job $job -Timeout 600)) {
            throw 'Tiempo agotado (10 minutos). Puede existir una instalacion parcial; verifica antes de reintentar.'
        }
        $result = Receive-Job $job -ErrorAction Stop
        if (-not $result.Ok) { throw $result.Detail }
        Write-Host "[INFO] $($Name): $($result.Detail)" -ForegroundColor Cyan
    } catch {
        Write-Host "[ERROR DE INSTALACION] $($Name): $($_.Exception.Message)" -ForegroundColor Red
        Write-Host '  Revisa Internet, PSGallery, PowerShellGet, PackageManagement y permisos locales.'
        Write-Host '  Diagnostico: Get-Module -ListAvailable PowerShellGet,PackageManagement | Select Name,Version,Path'
        Write-Host '  Guia de reparacion: https://learn.microsoft.com/powershell/gallery/powershellget/install-powershellget'
    } finally {
        if ($job) { Remove-Job $job -Force -ErrorAction SilentlyContinue }
    }
}
Write-Host ''
Write-Host "AB-650 v2.0.1 | Validando: $Demo" -ForegroundColor Cyan
$allResults = @()
foreach ($service in $services) {
    $results = @(Get-ServiceResults -Service $service -Checks $checks)
    foreach ($result in $results) { Show-ModuleResult -Result $result -Service $service }
    if ($Instalar) {
        $pending = @($results | Where-Object { $_.State -in @('FALTANTE','VERSION') })
        if ($pending.Count) {
            foreach ($missing in $pending) {
                Install-MissingModule -Name $missing.Name -Service $service
            }
            Write-Host 'Revalidando en una sesion limpia...' -ForegroundColor Cyan
            $results = @(Get-ServiceResults -Service $service -Checks $checks)
            foreach ($result in $results) { Show-ModuleResult -Result $result -Service $service }
        }
    }
    $allResults += $results
}
$okCount = @($allResults | Where-Object State -eq 'OK').Count
$errorCount = @($allResults | Where-Object State -ne 'OK').Count
Write-Host ''
Write-Host "Resumen: $okCount modulos OK / $errorCount pendientes." -ForegroundColor Cyan
if ($failed -or $errorCount) {
    Write-Host "[PENDIENTE] AB-650 $($Demo): no continuar hasta resolver los requisitos." -ForegroundColor Red
    if (-not $Instalar -and @($allResults | Where-Object { $_.State -in @('FALTANTE','VERSION') }).Count) {
        Write-Host "  Para instalar solo los modulos faltantes: .\Test-DemoRequisitos.ps1 -Demo $Demo -Instalar"
    }
    exit 1
}
Write-Host "[OK] AB-650 $($Demo): requisitos locales validados." -ForegroundColor Green
Write-Host 'Comprueba autenticacion, licencias y permisos del tenant en el paso de conexion.'
exit 0
