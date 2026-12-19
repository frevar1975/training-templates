# AB-650 · Demo 02.2 — Teams y canales privados

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-02\template\demo-02-teams`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-PrivateChannelDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('MicrosoftTeams')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Usa una sesión independiente de MicrosoftTeams; comprueba que las cuentas y el equipo existen. El inicio por dispositivo es alternativa solo si la organización lo permite.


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
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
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


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Comprobar sesión de Teams (Parcial)

- **Ruta:** [Teams admin center](https://admin.teams.microsoft.com/) → Teams admin center → Teams → Manage teams.
- **En pantalla:** Inicia sesión como Teams Administrator autorizado; verifica que puedes ver equipos. Módulo y modo de autenticación de PowerShell se revisan por comando.
- **Evidencia:** Acceso correcto al tenant.
- [Documentación oficial: Administrar equipos](https://learn.microsoft.com/en-us/MicrosoftTeams/manage-teams-skypeforbusiness-admin-center).

### Paso 2 — Crear equipo y canal (Acción alternativa)

- **Ruta:** [Microsoft Teams web](https://teams.microsoft.com/) → Teams → Crear equipo privado → AB650-DealRoom → Agregar canal privado Negotiation.
- **En pantalla:** Usa una cuenta propietaria autorizada; reutiliza el equipo si coincide. Añade Megan/Alex como propietarios de equipo, Isaiah/Lynne/Joni como miembros; crea Negotiation privado y agrega solo Isaiah (promover propietario) y Lynne, más el creador propietario según el escenario.
- **Evidencia:** Equipo Private, canal Private, roles y descripción del ejercicio.
- [Documentación oficial: Canales privados](https://support.microsoft.com/es-es/teams/teams-channels/create-a-standard-private-or-shared-channel-in-microsoft-teams).

### Paso 3 — Separar roles (Lectura)

- **Ruta:** [Microsoft Teams web](https://teams.microsoft.com/) → AB650-DealRoom → Administrar equipo → Miembros; Negotiation → Administrar canal.
- **En pantalla:** Compara miembros del equipo y del canal privado. No presupongas que propietario de equipo es propietario o miembro del canal.
- **Evidencia:** Megan/Alex/Joni no pertenecen al canal; Isaiah propietario, Lynne miembro.
- [Documentación oficial: Canales privados](https://support.microsoft.com/es-es/teams/teams-channels/create-a-standard-private-or-shared-channel-in-microsoft-teams).

### Paso 4 — Ver sitio del canal (Lectura)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → SharePoint admin center → Sites → Active sites → AB650-DealRoom → Channel sites → Negotiation.
- **En pantalla:** Abre el detalle del sitio separado AB650-DealRoom-Negotiation y su asociación. No edites permisos de miembros directamente allí.
- **Evidencia:** Sitio de canal independiente asociado al equipo.
- [Documentación oficial: Administrar equipos](https://learn.microsoft.com/en-us/MicrosoftTeams/manage-teams-skypeforbusiness-admin-center).

### Paso 5 — Validar con usuarios (Lectura)

- **Ruta:** [Microsoft Teams web](https://teams.microsoft.com/) → Teams web InPrivate → Isaiah o Joni → AB650-DealRoom.
- **En pantalla:** En sesiones independientes revisa la lista de canales: Isaiah debe ver Negotiation y Joni no. No uses credenciales ni roles del administrador para la prueba.
- **Evidencia:** Acceso efectivo comparado, no solo inventario de roles.
- [Documentación oficial: Canales privados](https://support.microsoft.com/es-es/teams/teams-channels/create-a-standard-private-or-shared-channel-in-microsoft-teams).

### Paso 6 — Repetir sin recrear (Acción alternativa)

- **Ruta:** [Microsoft Teams web](https://teams.microsoft.com/) → Negotiation → Administrar canal → Miembros.
- **En pantalla:** Para el ciclo opcional, retira solo a Lynne del canal y luego restáurala como miembro, verificando que permanezca en el equipo. No borres equipo/canal.
- **Evidencia:** Membresía específica restaurada; equipo intacto.
- [Documentación oficial: Canales privados](https://support.microsoft.com/es-es/teams/teams-channels/create-a-standard-private-or-shared-channel-in-microsoft-teams).
