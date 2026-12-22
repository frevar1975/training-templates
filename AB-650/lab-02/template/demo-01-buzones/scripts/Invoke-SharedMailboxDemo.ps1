# AB-650 Demo 02.01 | Shared mailbox, delegation and repeatable diagnosis
# Windows PowerShell 5.1 x64; connect to Exchange Online before running.
# No deletion, license changes, password changes or external email.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$')]
    [string]$Tenant,
    [Parameter(Mandatory=$true)]
    [ValidateSet('Prepare','RegisterPortal','Status','Diagnostics','FullAccess','SendAs','Trace','RepairFullAccess','Reset')]
    [string]$Action,
    [ValidatePattern('^[A-Za-z0-9-]{4,40}$')]
    [string]$RunId
)
$ErrorActionPreference = 'Stop'
if ($Tenant -in @('tu-tenant.onmicrosoft.com','yourtenant.onmicrosoft.com','tenant.onmicrosoft.com')) {
    throw 'Use the real authorized training tenant.'
}
$alias = 'ab650-training-support'
$address = "$alias@$Tenant"
$delegate = "DiegoS@$Tenant"
$recipient = "JoniS@$Tenant"
$mark = 'AB650-Lab2-Demo02.1'
$display = 'AB650 Training Support'
$null = Get-AcceptedDomain -Identity $Tenant -ErrorAction Stop
foreach ($user in @($delegate,$recipient)) {
    $userMailbox = Get-Mailbox -Identity $user -ErrorAction Stop
    if ($userMailbox.RecipientTypeDetails -ne 'UserMailbox') { throw "Licensed test user mailbox required: $user" }
}
function Confirm-Action {
    param([string]$Word,[string]$Prompt)
    if ((Read-Host "$Prompt Type $Word to continue") -cne $Word) { throw 'Operation canceled; no further actions.' }
}
$found = @(Get-Mailbox -Filter "Alias -eq '$alias'" -ErrorAction Stop)
if ($found.Count -gt 1) { throw 'Ambiguous demo mailbox; stop.' }
if ($found.Count -eq 0) {
    if ($Action -ne 'Prepare') { throw 'Demo mailbox not found. Run Prepare or create it through the portal.' }
    # Do not silently use another recipient with the same SMTP address.
    $collision = Get-Recipient -Identity $address -ErrorAction SilentlyContinue
    if ($collision) { throw 'Address already belongs to a recipient; do not overwrite it.' }
    Write-Host "Target: $address / Diego: $delegate / Joni: $recipient"
    Confirm-Action 'CREAR' 'Create an isolated training shared mailbox?'
    New-Mailbox -Shared -Name 'AB650-Training-Support' -DisplayName $display -Alias $alias -PrimarySmtpAddress $address -ErrorAction Stop | Out-Null
    # If this write fails, do not recreate/delete the mailbox. Review it and use RegisterPortal only after verification.
    Set-Mailbox -Identity $address -CustomAttribute15 $mark -ErrorAction Stop
    $box = Get-Mailbox -Identity $address -ErrorAction Stop
} else {
    $box = $found[0]
}
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or $box.PrimarySmtpAddress.ToString() -ne $address -or $box.Alias -ne $alias) {
    throw 'Mailbox does not match this demo. Stop; never adopt, delete or modify another mailbox.'
}
if ($Action -eq 'RegisterPortal' -and $box.CustomAttribute15 -ne $mark) {
    if ($box.CustomAttribute15 -or $box.DisplayName -ne $display) { throw 'Conflicting marker or display name. Do not adopt.' }
    $box | Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails,CustomAttribute15 | Out-Host
    Get-MailboxPermission -Identity $address | Format-Table User,AccessRights,Deny,IsInherited | Out-Host
    Get-RecipientPermission -Identity $address | Format-Table Trustee,AccessRights,IsInherited | Out-Host
    Confirm-Action 'REGISTRAR' 'Verify this exact empty-marker object is your isolated training mailbox, not an operational mailbox. Register its lab marker?'
    Set-Mailbox -Identity $address -CustomAttribute15 $mark -ErrorAction Stop
    $box = Get-Mailbox -Identity $address -ErrorAction Stop
}
if ($box.CustomAttribute15 -ne $mark) {
    throw 'Unmarked mailbox. Continue entirely in portal, or RegisterPortal after reviewing ownership and confirming. No automatic adoption.'
}
function Get-FullEntries {
    Get-MailboxPermission -Identity $address -User $delegate -ErrorAction Stop
}
function Get-Full {
    Get-FullEntries | Where-Object { $_.AccessRights -contains 'FullAccess' -and !$_.Deny -and !$_.IsInherited }
}
function Get-Send {
    Get-RecipientPermission -Identity $address -Trustee $delegate -ErrorAction Stop |
        Where-Object { $_.AccessRights -contains 'SendAs' -and !$_.IsInherited -and ($null -eq $_.AccessControlType -or $_.AccessControlType -eq 'Allow') }
}
function Assert-NoDirectDeny {
    if (@(Get-FullEntries | Where-Object { $_.AccessRights -contains 'FullAccess' -and $_.Deny }).Count) {
        throw 'A FullAccess deny entry exists. Do not override or remove deny entries; review separately.'
    }
}
function Show-Status {
    [PSCustomObject]@{
        Mailbox = $address
        Type = $box.RecipientTypeDetails
        DemoMarker = $box.CustomAttribute15
        Delegate = $delegate
        Recipient = $recipient
        FullAccessDirect = (@(Get-Full).Count -gt 0)
        SendAsDirect = (@(Get-Send).Count -gt 0)
        HiddenFromAddressListsEnabled = $box.HiddenFromAddressListsEnabled
    }
}
switch ($Action) {
    'Prepare' {
        Write-Host '[OK] Demo mailbox confirmed. Verify sign-in is BLOCKED for the shared mailbox in Microsoft 365 admin center.'
        Show-Status
    }
    'RegisterPortal' { Write-Host '[OK] Lab marker confirmed.'; Show-Status }
    'Status' { Show-Status }
    'Diagnostics' {
        Write-Host '--- Mailbox properties ---'
        $box | Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails,HiddenFromAddressListsEnabled,CustomAttribute15 | Out-Host
        Write-Host '--- Direct permissions (all entries; only read) ---'
        Get-MailboxPermission -Identity $address | Format-Table User,AccessRights,Deny,IsInherited -AutoSize | Out-Host
        Get-RecipientPermission -Identity $address | Format-Table Trustee,AccessRights,IsInherited -AutoSize | Out-Host
        Write-Host '--- Outlook Web and store ---'
        Get-CASMailbox -Identity $address | Format-List OWAEnabled | Out-Host
        Get-MailboxStatistics -Identity $address | Format-List DisplayName,MailboxGuid,ItemCount | Out-Host
        Show-Status
    }
    'FullAccess' {
        Assert-NoDirectDeny
        if (@(Get-Full).Count) { Write-Host '[OK] Direct FullAccess already present; no changes.' }
        else {
            Confirm-Action 'FULLACCESS' "Verify the demo mailbox sign-in remains blocked. Grant only FullAccess to $delegate?"
            Add-MailboxPermission -Identity $address -User $delegate -AccessRights FullAccess -InheritanceType All -AutoMapping:$false -Confirm:$false -ErrorAction Stop | Out-Null
        }
        Show-Status
    }
    'SendAs' {
        if (@(Get-Send).Count) { Write-Host '[OK] Direct SendAs already present; no changes.' }
        else {
            Confirm-Action 'SENDAS' "Verify the demo mailbox sign-in remains blocked. Grant only SendAs to $delegate?"
            Add-RecipientPermission -Identity $address -Trustee $delegate -AccessRights SendAs -Confirm:$false -ErrorAction Stop | Out-Null
        }
        Show-Status
    }
    'Trace' {
        if (-not $RunId) { throw 'Provide -RunId with the unique ID used in the test subject. No previous message is evidence for this run.' }
        $subject = "AB650-0201-$RunId"
        if (-not (Get-Command Get-MessageTraceV2 -ErrorAction SilentlyContinue)) { throw 'Get-MessageTraceV2 is unavailable. Verify Exchange Online connection, RBAC and module version.' }
        $end = Get-Date
        $traceRows = @(Get-MessageTraceV2 -SenderAddress $address -RecipientAddress $recipient -StartDate ($end.AddHours(-1)) -EndDate $end |
            Where-Object { $_.Subject -eq $subject })
        if (!$traceRows.Count) { Write-Host "[PENDING] No trace for exact subject $subject. Wait and retry; do not resend automatically." -ForegroundColor Yellow }
        else { $traceRows | Select-Object Received,SenderAddress,RecipientAddress,Subject,Status,MessageTraceId }
        # Delivered proves transport delivery, not who authored the message. Confirm From in Joni's Outlook.
    }
    'RepairFullAccess' {
        Assert-NoDirectDeny
        if (@(Get-Full).Count -eq 0) { throw 'No direct FullAccess to repair. Use FullAccess if authorized.' }
        Confirm-Action 'REPARAR' "Only for the lab after diagnostics and a fresh session. Temporarily remove and restore Diego's direct FullAccess on $address? (AutoMapping false; SendAs unchanged.)"
        Remove-MailboxPermission -Identity $address -User $delegate -AccessRights FullAccess -InheritanceType All -Confirm:$false -ErrorAction Stop
        try {
            Add-MailboxPermission -Identity $address -User $delegate -AccessRights FullAccess -InheritanceType All -AutoMapping:$false -Confirm:$false -ErrorAction Stop | Out-Null
        } catch {
            Write-Warning 'Removal succeeded but regrant failed. Verify Status and restore FullAccess explicitly; do not recreate mailbox.'
            throw
        }
        Show-Status
        Write-Host 'Wait for propagation and test again in a new InPrivate window. This repair does not prove the cause of the error.'
    }
    'Reset' {
        Confirm-Action 'REINICIAR' "Remove only Diego's DIRECT FullAccess and SendAs on the marked demo $address? Keep users, mailbox, messages and every other assignment."
        if (@(Get-Send).Count) {
            Remove-RecipientPermission -Identity $address -Trustee $delegate -AccessRights SendAs -Confirm:$false -ErrorAction Stop
        }
        if (@(Get-Full).Count) {
            Remove-MailboxPermission -Identity $address -User $delegate -AccessRights FullAccess -InheritanceType All -Confirm:$false -ErrorAction Stop
        }
        Show-Status
        if (@(Get-Full).Count -or @(Get-Send).Count) { throw 'Direct grant still reported. Wait and check Status; do not repeat writes blindly.' }
        Write-Host '[OK] Direct grants absent. Check effective access in a fresh session after propagation. Indirect grants are not removed.'
    }
}
