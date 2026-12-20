#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Demo,
    [switch]$Simulacion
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
if (-not $demos.ContainsKey($Demo)) {
    throw "Demo desconocida: $Demo. Opciones: $($demos.Keys | Sort-Object)."
}
if ($Simulacion -and $Demo -ne '01.02') {
    throw '-Simulacion solo aplica a la demo DNS 01.02.'
}
if ($PSVersionTable.PSEdition -ne 'Desktop' -or -not [Environment]::Is64BitProcess) {
    throw 'Abre Windows PowerShell 5.1 de 64 bits con powershell.exe -NoProfile.'
}
Write-Host "[OK] Windows PowerShell $($PSVersionTable.PSVersion) x64"

$required = @($demos[$Demo])
if ($required.Count) {
    $release = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -Name Release).Release
    if ($release -lt 461808) { throw 'Se requiere .NET Framework 4.7.2 o posterior.' }
    Write-Host '[OK] .NET Framework 4.7.2 o posterior'
}
if ($Demo -eq '01.02' -and -not $Simulacion) {
    $null = Get-Command Resolve-DnsName
    Write-Host '[OK] Resolve-DnsName'
}
if ($Demo -eq '01.04') {
    $null = Get-Command Test-NetConnection
    Write-Host '[OK] Test-NetConnection'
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
if ($Demo -eq '02.02') { $checks[$teams] += @('Get-TeamChannel', 'Add-TeamChannelUser', 'Remove-TeamChannelUser') }
if ($Demo -eq '02.03') { $checks[$teams] += @('Get-CsTeamsMeetingPolicy', 'Grant-CsTeamsMeetingPolicy') }
if ($Demo -eq '02.04') { $checks[$spo] += @('Get-SPOUser', 'Set-SPOSiteGroup') }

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

$failed = $false
foreach ($service in $services) {
    # Each workload uses its own process to avoid shared assembly conflicts.
    $job = Start-Job -ArgumentList $service, $checks -ScriptBlock {
        param($service, $checks)
        $ErrorActionPreference = 'Stop'
        foreach ($name in $service.Names) {
            try {
                $version = if ($service.Exact) {
                    @{ RequiredVersion = $service.Minimum }
                } else {
                    @{ MinimumVersion = $service.Minimum }
                }
                $module = Import-Module -Name $name @version -PassThru |
                    Where-Object Name -eq $name | Select-Object -First 1
                foreach ($command in $checks[$name]) {
                    $null = Get-Command ($name + '\' + $command)
                }
                if ($name -eq 'Microsoft.Online.SharePoint.PowerShell' -and
                    -not (Get-Command Connect-SPOService).Parameters.ContainsKey('UseSystemBrowser')) {
                    throw 'Connect-SPOService no admite UseSystemBrowser. Actualiza el modulo de SharePoint Online.'
                }
                [pscustomobject]@{ Ok = $true; Message = "$name $($module.Version)" }
            } catch {
                [pscustomobject]@{ Ok = $false; Message = "$name ($($service.Minimum)): $($_.Exception.Message)" }
            }
        }
    }
    try {
        if (-not (Wait-Job $job -Timeout 90)) {
            throw "Tiempo agotado al importar $($service.Names -join ', ')."
        }
        $results = @(Receive-Job $job -ErrorAction Stop)
        if ($results.Count -ne $service.Names.Count) {
            throw "Validacion incompleta: $($service.Names -join ', ')."
        }
        foreach ($result in $results) {
            if ($result.Ok) { Write-Host "[OK] $($result.Message)" }
            else {
                $failed = $true
                Write-Host "[ERROR] $($result.Message)" -ForegroundColor Red
            }
        }
    } finally {
        Remove-Job $job -Force
    }
}
if ($failed) { throw "AB-650 demo ${Demo}: revisa los requisitos marcados antes de continuar." }
Write-Host "[OK] Demo ${Demo}: requisitos locales validados. Comprueba acceso y permisos en el paso de conexion." -ForegroundColor Green
