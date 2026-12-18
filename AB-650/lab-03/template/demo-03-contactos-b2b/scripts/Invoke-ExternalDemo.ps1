[CmdletBinding()]
param([Parameter(Mandatory)][string]$Tenant,[ValidateSet('Contact','Guest','Policy','Summary')][string]$Mode='Policy',[string]$Admin,[switch]$Apply)
$ErrorActionPreference = 'Stop'
if ($Tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]{0,62}\.onmicrosoft\.com$' -or $Tenant -in @('tu-tenant.onmicrosoft.com','yourtenant.onmicrosoft.com')) { throw 'Indique el dominio real de un tenant autorizado.' }
function Connect-LabGraph([string[]]$Scopes) {
    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    if (Get-MgContext) { Disconnect-MgGraph | Out-Null }
    Connect-MgGraph -TenantId $Tenant -Scopes $Scopes -ContextScope Process -NoWelcome -ErrorAction Stop
    $ctx = Get-MgContext
    if (!$ctx -or $ctx.AuthType -ne 'Delegated' -or $ctx.Account -notlike "*@$Tenant") { throw 'La cuenta administrativa debe pertenecer al dominio indicado.' }
    foreach ($s in $Scopes) { if ($ctx.Scopes -notcontains $s) { throw "Falta el permiso $s." } }
}

if ($Mode -eq 'Contact') {
    if (!$Admin -or $Admin -notlike "*@$Tenant") { throw 'Indique -Admin con el UPN autorizado de este tenant.' }
    Import-Module ExchangeOnlineManagement -ErrorAction Stop
    $params=@{UserPrincipalName=$Admin;ShowBanner=$false;ErrorAction='Stop'}
    if ((Get-Command Connect-ExchangeOnline).Parameters.ContainsKey('DisableWAM')) { $params.DisableWAM=$true }
    Connect-ExchangeOnline @params
    $name='AB650 Woodgrove - AP Desk'; $alias='ab650-l3-apdesk'; $email='ab650-apdesk@example.com'
    $existing=@(Get-Recipient -Filter "Alias -eq '$alias'" -ErrorAction Stop)
    if ($existing.Count -eq 0) {
        if (!$Apply -or (Read-Host 'Escriba CREAR para el contacto ficticio') -cne 'CREAR') { Write-Host 'Contacto no encontrado. No se modifico nada.'; return }
        New-MailContact -Name $name -DisplayName $name -Alias $alias -ExternalEmailAddress $email -ErrorAction Stop | Out-Null
    } elseif ($existing.Count -ne 1 -or $existing[0].RecipientTypeDetails -ne 'MailContact' -or $existing[0].DisplayName -ne $name) { throw 'Alias ocupado por otro destinatario.' }
    $c=Get-MailContact -Identity $alias -ErrorAction Stop
    if (($c.ExternalEmailAddress.ToString() -replace '^smtp:','') -ne $email) { throw 'Direccion externa diferente; no se modifica.' }
    $c | Select-Object DisplayName,Alias,ExternalEmailAddress,RecipientTypeDetails
    return
}
if ($Mode -eq 'Policy') {
    Connect-LabGraph @('Policy.Read.All')
    $p=Invoke-MgGraphRequest -Method GET -Uri 'https://graph.microsoft.com/v1.0/policies/authorizationPolicy' -ErrorAction Stop
    [pscustomobject]@{AllowInvitesFrom=$p.allowInvitesFrom}
    return
}
if ($Mode -eq 'Summary') {
    Connect-LabGraph @('User.Read.All')
    $uri='https://graph.microsoft.com/v1.0/users?$filter=userType%20eq%20%27Guest%27&$select=userType,externalUserState,accountEnabled'
    $summary=@(do {
        $r=Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop
        foreach ($u in $r.value) { [pscustomobject]@{Type=$u.userType;State=$u.externalUserState;Enabled=$u.accountEnabled} }
        $uri=$r.'@odata.nextLink'
    } while ($uri))
    $summary | Group-Object Type,State,Enabled | Select-Object Name,Count
    return
}
Connect-LabGraph @('User.Invite.All','User.Read.All')
$name='AB650 Invitado Externo';$email='ab650-l3-guest@example.com'
$f=[Uri]::EscapeDataString("displayName eq '$name' or mail eq '$email'")
$r=Invoke-MgGraphRequest -Method GET -Uri ('https://graph.microsoft.com/v1.0/users?$filter={0}&$select=id,displayName,mail,otherMails,userType,externalUserState' -f $f) -ErrorAction Stop
$items=@($r.value | Where-Object { $_ })
if ($items.Count -eq 0) {
    if (!$Apply -or (Read-Host 'Escriba INVITAR para crear el invitado sin correo de invitacion') -cne 'INVITAR') { return }
    $body=@{invitedUserDisplayName=$name;invitedUserEmailAddress=$email;invitedUserType='Guest';inviteRedirectUrl='https://myapps.microsoft.com';sendInvitationMessage=$false}
    try {
        $i=Invoke-MgGraphRequest -Method POST -Uri 'https://graph.microsoft.com/v1.0/invitations' -Body ($body | ConvertTo-Json) -ContentType 'application/json' -ErrorAction Stop
        $id=$i.invitedUser.id
        if (!$id) { throw 'Sin Object ID.' }
    } catch {
        Write-Warning 'Solicitud de invitacion no confirmada. Revise el error y las politicas; no cambie defensas ni repita con direcciones de terceros.'
        throw
    } finally { Remove-Variable i -ErrorAction SilentlyContinue }
} elseif ($items.Count -eq 1 -and $items[0].userType -eq 'Guest' -and $items[0].displayName -eq $name -and ($items[0].mail -eq $email -or $items[0].otherMails -contains $email)) { $id=$items[0].id }
else { throw 'Identidad fuera del escenario.' }
$u=Invoke-MgGraphRequest -Method GET -Uri ('https://graph.microsoft.com/v1.0/users/{0}?$select=displayName,userType,externalUserState' -f $id) -ErrorAction Stop
[pscustomobject]@{Name=$u.displayName;Type=$u.userType;State=$u.externalUserState}
