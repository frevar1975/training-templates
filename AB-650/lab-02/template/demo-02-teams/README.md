# AB-650 · Demo 02.2 — Teams y canales privados

## Iniciar

Desde esta carpeta ejecuta:

```powershell
Start-Process .\index.html
```


El index general del curso también permite abrir esta guía. Introduce dominio y alias de administrador; los comandos se personalizan sin guardar contraseñas. 

## Caso y requisitos

Equipo ficticio AB650-DealRoom (Private), descripción AB650 Lab 2 - Colaboracion reproducible, y canal Negotiation (Private), descripción AB650 Lab 2 - Canal privado de prueba. Usa un tenant autorizado con Teams habilitado y cuentas de prueba MeganB, AlexW, IsaiahL, LynneR y JoniS. No uses equipos reales ni otorgues roles administrativos del tenant a alumnos.

Windows PowerShell 5.1 y MicrosoftTeams. Versión manual verificada: 8.1.0. Algunos comandos de membresía de canales aparecen como preview en Microsoft Learn; confirma disponibilidad en la instalación o realiza el cambio desde Teams. 

## Conectar y preparar

En sesión independiente (powershell.exe -NoProfile), instala MicrosoftTeams si falta y conecta:

```powershell
$tenant = "tu-tenant.onmicrosoft.com"
$admin = "admin@$tenant"
$tenantId = Read-Host "Id del tenant (GUID)"
Import-Module MicrosoftTeams -ErrorAction Stop
Connect-MicrosoftTeams -TenantId $tenantId -AccountId $admin -ErrorAction Stop
# Si falla la conexion normal y la politica del tenant lo permite:
# Connect-MicrosoftTeams -TenantId $tenantId -UseDeviceAuthentication -ErrorAction Stop
```


En la prueba docente la conexión habitual y DisableWAM devolvieron AggregateException; el código de dispositivo en una sesión independiente funcionó. No compartir códigos de acceso ni intentar evadir restricciones de acceso condicional.

Desde la carpeta de esta demo:

```powershell
.\scripts\Invoke-PrivateChannelDemo.ps1 -Tenant $tenant -AdminUpn $admin -Action Prepare
.\scripts\Invoke-PrivateChannelDemo.ps1 -Tenant $tenant -AdminUpn $admin -Action Status
```


Prepare conserva el equipo y canal si coinciden el nombre, descripción y tipo. Valida que la cuenta de administración sea propietaria del escenario. Si una membresía acaba de cambiar, esperar propagación, consultar y repetir Prepare. No adopta un objeto con descripción diferente.

## Matriz de roles

| Usuario | Equipo | Canal Negotiation |
|---|---|---|
| Administrador | Owner | Owner |
| Megan | Owner | Sin membresía |
| Alex | Owner | Sin membresía |
| Isaiah | Member | Owner |
| Lynne | Member | Member |
| Joni | Member | Sin membresía |

En Teams Admin Center: Teams > Manage teams > AB650-DealRoom, inspecciona miembros y canales.
En SharePoint Admin Center: Sites > Active sites > AB650-DealRoom > Channel sites, abre AB650-DealRoom-Negotiation. Se comprobó la plantilla Team channel y la asociación al equipo. Es un sitio independiente creado automáticamente; gestiona los miembros desde Teams.

Como prueba opcional de acceso efectivo, inicia Teams en sesiones InPrivate independientes como Isaiah y Joni. Isaiah debe ver Negotiation, Joni debe ver General sin el canal privado. El rol de propietario del equipo no implica acceso al contenido de un canal privado si no es miembro. 

## Reutilización

No borrar ni recrear el equipo o canal. Para repetir, usar Prepare/Status. Ciclo opcional sobre Lynne exclusivamente, solo para practicar la separación entre equipo y canal:

```powershell
.\scripts\Invoke-PrivateChannelDemo.ps1 -Tenant $tenant -AdminUpn $admin -Action RestrictLynne
.\scripts\Invoke-PrivateChannelDemo.ps1 -Tenant $tenant -AdminUpn $admin -Action Status
.\scripts\Invoke-PrivateChannelDemo.ps1 -Tenant $tenant -AdminUpn $admin -Action RestoreLynne
.\scripts\Invoke-PrivateChannelDemo.ps1 -Tenant $tenant -AdminUpn $admin -Action Status
```


El script verifica el escenario, la membresía y el rol de Lynne y pide confirmación. No modifica otros usuarios ni elimina recursos. Espera propagación entre cambios. Esta extensión es nueva y no se ha ejecutado en el tenant.

## Evidencia y límites

Se verificaron los comandos manuales de creación, membresía (incluida promoción de Isaiah), matriz de roles y sitio SharePoint separado. El instructor decidió cerrar sin probar inicio de sesión efectivo como Isaiah/Joni. El script consolidado y su ciclo opcional deben probarse en Windows. No publicar dominios reales, identificadores ni capturas con información privada.

## Fuentes

- https://learn.microsoft.com/en-us/microsoftteams/private-channels
- https://learn.microsoft.com/en-us/microsoftteams/manage-teams-in-modern-portal
- https://learn.microsoft.com/powershell/module/microsoftteams/new-teamchannel
- https://learn.microsoft.com/powershell/module/microsoftteams/add-teamchanneluser
- https://learn.microsoft.com/powershell/module/microsoftteams/remove-teamchanneluser
- https://learn.microsoft.com/powershell/module/microsoftteams/connect-microsoftteams
