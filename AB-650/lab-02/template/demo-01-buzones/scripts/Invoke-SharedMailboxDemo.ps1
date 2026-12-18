# AB-650 Demo 02.1: isolated shared mailbox. Windows PowerShell 5.1.
# Connect to Exchange Online in a fresh session before running.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Prepare','Status','FullAccess','SendAs','Reset')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
$alias = 'ab650-training-support'
$address = "$alias@$Tenant"
$delegate = "DiegoS@$Tenant"
$mark = 'AB650-Lab2-Demo02.1'
$null = Get-AcceptedDomain -Identity $Tenant -ErrorAction Stop
$found = @(Get-Mailbox -Filter "Alias -eq '$alias'" -ErrorAction Stop)
if ($found.Count -gt 1) { throw 'Ambiguous demo mailbox.' }
if ($found.Count -eq 0) {
    if ($Action -ne 'Prepare') { throw 'Demo mailbox not found. Run Prepare first.' }
    New-Mailbox -Shared -Name 'AB650-Training-Support' -DisplayName 'AB650 Training Support' -Alias $alias -PrimarySmtpAddress $address -ErrorAction Stop | Out-Null
    Set-Mailbox -Identity $address -CustomAttribute15 $mark -ErrorAction Stop
    $box = Get-Mailbox -Identity $address -ErrorAction Stop
} else {
    $box = $found[0]
}
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or
    $box.CustomAttribute15 -ne $mark -or
    $box.PrimarySmtpAddress.ToString() -ne $address) {
    throw 'Mailbox does not match this authorized demo. Stop and review; do not adopt or delete it automatically.'
}
$diego = Get-EXOMailbox -Identity $delegate -ErrorAction Stop
if ($diego.RecipientTypeDetails -ne 'UserMailbox') { throw 'Licensed test user mailbox required.' }
function Get-Full {
    Get-MailboxPermission -Identity $address -User $delegate -ErrorAction Stop |
        Where-Object { $_.AccessRights -contains 'FullAccess' -and !$_.Deny -and !$_.IsInherited }
}
function Get-Send {
    Get-RecipientPermission -Identity $address -Trustee $delegate -ErrorAction Stop |
        Where-Object { $_.AccessRights -contains 'SendAs' -and !$_.IsInherited }
}
if ($Action -in @('FullAccess','SendAs')) {
    Write-Host "Target: $address / delegate: $delegate"
    if ((Read-Host 'Confirm that direct sign-in is blocked for the demo mailbox and you want to grant this permission (YES)') -ne 'YES') {
        throw 'Operation canceled.'
    }
}
switch ($Action) {
    'Prepare' { Write-Host '[OK] Demo mailbox confirmed. Check blocked sign-in in Microsoft 365 admin center before granting delegation.' }
    'Status' {}
    'FullAccess' {
        if (!(Get-Full)) {
            Add-MailboxPermission -Identity $address -User $delegate -AccessRights FullAccess -InheritanceType All -AutoMapping:$false -Confirm:$true -ErrorAction Stop | Out-Null
        }
    }
    'SendAs' {
        if (!(Get-Send)) {
            Add-RecipientPermission -Identity $address -Trustee $delegate -AccessRights SendAs -Confirm:$true -ErrorAction Stop | Out-Null
        }
    }
    'Reset' {
        if ((Read-Host "Remove ONLY Diego's demo Full Access and Send As on $address (YES)") -ne 'YES') { throw 'Operation canceled.' }
        if (Get-Send) {
            Remove-RecipientPermission -Identity $address -Trustee $delegate -AccessRights SendAs -Confirm:$true -ErrorAction Stop
        }
        if (Get-Full) {
            Remove-MailboxPermission -Identity $address -User $delegate -AccessRights FullAccess -InheritanceType All -Confirm:$true -ErrorAction Stop
        }
    }
}
$full = @(Get-Full)
$send = @(Get-Send)
[PSCustomObject]@{
    Mailbox = $address
    Type = $box.RecipientTypeDetails
    DemoMarker = $box.CustomAttribute15
    Delegate = $delegate
    FullAccessDirect = ($full.Count -gt 0)
    SendAsDirect = ($send.Count -gt 0)
}
if ($Action -eq 'Reset' -and ($full.Count -gt 0 -or $send.Count -gt 0)) {
    throw 'Direct assignment still present. Check replication and rerun Status before another change.'
}
# This checks direct assignments, not effective access or message delivery.
