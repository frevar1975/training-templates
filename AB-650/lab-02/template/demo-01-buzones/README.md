# AB-650 · Demo 02.1 — Buzones compartidos y delegación

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-02\template\demo-01-buzones`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-SharedMailboxDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('ExchangeOnlineManagement')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Diego y Joni deben existir y tener buzón. Si el buzón compartido recién creado no abre, valida permisos y estadísticas y espera propagación; no elimines el objeto para resolverlo.


## Iniciar

Desde esta carpeta:

```powershell
Start-Process .\index.html
```

O usa el index general del curso. Introduce el dominio del tenant y el alias del administrador para generar comandos personalizados. La página no ejecuta comandos ni almacena claves.

## Caso

El equipo ficticio Training Support recibe correo en un buzón común. Diego opera con su identidad de usuario. Joni recibe únicamente mensajes de prueba. Se distinguen Full Access y Send As y se conserva bloqueado el inicio directo de la cuenta del buzón. No enviar correo a personas externas.

## Requisitos

- Tenant autorizado y cuentas de prueba DiegoS y JoniS con buzones de usuario.
- Windows PowerShell 5.1, ExchangeOnlineManagement y PowerShellGet actualizados; Microsoft 365 admin center y Exchange admin center. En la ejecución manual se usaron ExchangeOnlineManagement 3.11.1, PowerShellGet 2.2.6 y PackageManagement 1.4.8.1.
- Cuenta administrativa con privilegios necesarios de Exchange y gestión de usuarios cuando corresponda. No entregar acceso administrativo a alumnos sobre un tenant compartido.


## Preparación de módulos y reparación opcional

El paso 1 de la página es de solo lectura. Antes de copiar el paso 2, abre **desde la consola actual** `Start-Process powershell.exe -ArgumentList "-NoProfile"`, y ejecuta Paso 0 y paso 2 **en la nueva ventana**. Si el módulo ExchangeOnlineManagement está disponible, prueba primero la importación y conexión. No reinstales por rutina. Verifica `Get-ConnectionInformation` antes de continuar.

**Caso observado:** PowerShellGet 2.2.5 con PackageManagement 1.0.0.1. PowerShell Gallery indica que 2.2.5 exige PackageManagement 1.4.4 o superior. El comando Install-Module puede existir pero no cargarse. Si la conexión funciona, no hagas una actualización durante la clase. Si falla por las dependencias, repara por separado.

### Reparar solo si PowerShellGet no carga

En otra ventana limpia, no en una sesión con módulos Graph, Teams o Exchange cargados. Confirma que exista la versión 1.0.0.1 incluida en Windows PowerShell; úsala únicamente para instalar la dependencia.

```powershell
Get-Module -ListAvailable -Name PowerShellGet,PackageManagement |
    Select-Object Name,Version,Path
Import-Module PackageManagement -RequiredVersion 1.0.0.1 -ErrorAction Stop
Import-Module PowerShellGet -RequiredVersion 1.0.0.1 -ErrorAction Stop
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force -ErrorAction Stop
Install-Module PackageManagement -RequiredVersion 1.4.8.1 -Repository PSGallery -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop
```

Si un comando falla, detente y revisa el mensaje; no borres módulos del sistema ni cambies políticas de ejecución globales. Tras instalar, cierra esa ventana y abre otra con -NoProfile. Comprueba:

```powershell
Import-Module PackageManagement -MinimumVersion 1.4.4 -ErrorAction Stop
Import-Module PowerShellGet -MinimumVersion 2.2.5 -ErrorAction Stop
Get-Module PackageManagement,PowerShellGet | Select-Object Name,Version
Get-Command Install-Module -ErrorAction Stop
```

Solo si realmente falta ExchangeOnlineManagement (o se requiere actualizar por una incompatibilidad confirmada), instala desde PSGallery en una sesión sin Exchange cargado, con autorización:

```powershell
Install-Module ExchangeOnlineManagement -Repository PSGallery -Scope CurrentUser -Force -ErrorAction Stop
```

Cierra y abre una sesión nueva antes de importar. `-DisableWAM` está disponible desde ExchangeOnlineManagement 3.7.2-Preview1; comprueba `(Get-Command Connect-ExchangeOnline).Parameters.ContainsKey('DisableWAM')` y úsalo solo si WAM falla y devuelve True. No deshabilita MFA. No uses -DisableWAM con 3.7.1.

Documentación oficial: [dependencias PowerShellGet 2.2.5](https://www.powershellgallery.com/packages/PowerShellGet/2.2.5), [instalación de gestor de paquetes](https://learn.microsoft.com/powershell/gallery/powershellget/install-powershellget), [Connect-ExchangeOnline](https://learn.microsoft.com/powershell/module/exchangepowershell/connect-exchangeonline).


## Ejecución reutilizable

Desde la carpeta de la demo, con Exchange Online conectado en una sesión dedicada:

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
.\scripts\Invoke-SharedMailboxDemo.ps1 -Tenant $tenant -Action Prepare
.\scripts\Invoke-SharedMailboxDemo.ps1 -Tenant $tenant -Action Status
```

Confirma el bloqueo de inicio de sesión de AB650 Training Support en el centro de administración. Después usa el portal de Exchange, Recipients > Mailboxes > AB650 Training Support > Delegation, para conceder Full Access y más tarde Send As exclusivamente a Diego. Alternativamente, el script ofrece las acciones FullAccess y SendAs, con confirmación. Las acciones se limitan al buzón con marca AB650-Lab2-Demo02.1 y la dirección exacta del escenario. Si la creación se interrumpe antes de aplicar la marca, no se adopta automáticamente el objeto: revisa manualmente qué ocurrió.

Prueba desde Outlook con Diego en una ventana InPrivate. Si la apertura independiente devuelve AccessDenied / 500, en el Outlook de Diego usa clic derecho sobre Carpetas y agrega el buzón compartido. Comprueba las carpetas; prueba desde el remitente del buzón con un mensaje interno ficticio a Joni. Revisa la bandeja de Joni para verificar recepción y remitente; un elemento en Enviados no basta para probar entrega.

## Reinicio

```powershell
.\scripts\Invoke-SharedMailboxDemo.ps1 -Tenant $tenant -Action Reset
.\scripts\Invoke-SharedMailboxDemo.ps1 -Tenant $tenant -Action Status
```

Confirma solo la retirada de las asignaciones directas de Diego para este buzón. No se elimina ningún buzón, usuario, licencia, mensaje ni permiso del sistema. El resultado esperado es FullAccessDirect=False y SendAsDirect=False; verifica propagación antes de iniciar otra clase. Si existen grupos o delegaciones ajenas que otorguen acceso efectivo, no se corrigen automáticamente; revisa el escenario.

## Incidencias observadas y soluciones

- Conflicto PackageManagement al instalar: sigue la reparación opcional anterior, en una sesión nueva; no reinstales módulos automáticamente.
- MissingMethodException / WithBroker: usar powershell.exe -NoProfile, importar ExchangeOnlineManagement y conectar con -DisableWAM temporalmente si WAM falla. MFA permanece aplicable.
- Aviso 0x8004010F durante creación/replicación: confirmar marca y tipo del buzón, revisar Get-MailboxStatistics y Get-CASMailbox; no crear otro.
- Error 500 accessDenied al abrir otra pestaña: la apertura mediante carpeta compartida desde el Outlook del usuario funcionó en la prueba; verificar propagación y salud del servicio si reaparece.

## Resultado de la prueba docente

Se confirmó configuración de ambas delegaciones en PowerShell/portal (Full Access por PowerShell, Send As por portal), apertura del árbol de carpetas en Outlook y presencia de un mensaje de prueba dirigido a Joni en Sent Items. No se confirmó recepción/remitente desde la sesión de Joni ni el rechazo de envío antes de conceder Send As; son validaciones adicionales incluidas en la guía. Los comandos manuales se comprobaron durante la sesión, pero esta versión consolidada del script y el reinicio aún deben probarse en Windows.

## Fuentes

- https://learn.microsoft.com/en-us/exchange/recipients-in-exchange-online/manage-permissions-for-recipients
- https://support.microsoft.com/en-gb/outlook/sharing/open-and-use-a-shared-mailbox-in-outlook
- https://learn.microsoft.com/en-us/troubleshoot/exchange/administration/wam-integration-issues
- https://learn.microsoft.com/en-us/troubleshoot/exchange/user-and-shared-mailboxes/delays-provision-mailbox-sync-changes
- https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/02-enable-collaboration-govern-content.html


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Preparar sesión (Parcial)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Exchange admin center → Cuenta activa.
- **En pantalla:** Abre el EAC en navegador con el administrador autorizado. La versión del módulo y sus dependencias se comprueban exclusivamente con PowerShell.
- **Evidencia:** EAC accesible para el actor correcto.
- [Documentación oficial: Buzones compartidos](https://learn.microsoft.com/en-us/exchange/collaboration/shared-mailboxes/create-shared-mailboxes).

### Paso 2 — Conectar visualmente (Parcial)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Exchange admin center → Destinatarios / Recipients → Buzones.
- **En pantalla:** Comprueba la cuenta del menú superior, selecciona el tenant y verifica que puedes listar buzones. Esto no comprueba el token de PowerShell.
- **Evidencia:** Acceso administrativo del navegador confirmado.
- [Documentación oficial: Buzones compartidos](https://learn.microsoft.com/en-us/exchange/collaboration/shared-mailboxes/create-shared-mailboxes).

### Paso 3 — Crear buzón compartido (Acción alternativa)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Recipients → Mailboxes → Add a shared mailbox.
- **En pantalla:** Crea AB650 Training Support con alias ab650-training-support solo si no existe. Si ya está, confirma tipo y escenario; comprueba bloqueo de inicio en Microsoft 365. La marca CustomAttribute15 del script no se garantiza por esta ruta.
- **Evidencia:** Buzón compartido correcto; no se inicia sesión como el buzón.
- [Documentación oficial: Buzones compartidos](https://learn.microsoft.com/en-us/exchange/collaboration/shared-mailboxes/create-shared-mailboxes).

### Paso 4 — Conceder Full Access (Acción alternativa)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation → Read and manage (Full Access).
- **En pantalla:** Observa la línea base de ambas delegaciones. Agrega solo a Diego en Full Access y guarda; deja Send As vacío hasta la fase siguiente.
- **Evidencia:** Diego figura en Full Access sin Send As.
- [Documentación oficial: Buzones compartidos](https://learn.microsoft.com/en-us/exchange/collaboration/shared-mailboxes/create-shared-mailboxes).

### Paso 5 — Probar apertura (Lectura)

- **Ruta:** [Outlook web](https://outlook.office.com/) → Outlook Web (Diego) → Carpetas → Agregar carpeta o buzón compartido.
- **En pantalla:** En ventana InPrivate, inicia sesión como Diego. Agrega el buzón; si Abrir otro buzón da AccessDenied/500 usa la vista de carpetas y confirma permisos/propagación.
- **Evidencia:** Carpetas del buzón accesibles con identidad propia, no permiso de envío.
- [Documentación oficial: Abrir un buzón compartido](https://support.microsoft.com/es-es/outlook/sharing/open-and-use-a-shared-mailbox-in-outlook).

### Paso 6 — Conceder Send As y probar (Acción alternativa)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation → Send as.
- **En pantalla:** Agrega Diego en Send As. En Outlook con Diego muestra el campo De y selecciona el buzón; envía exclusivamente un mensaje ficticio a Joni. Verifica recepción y remitente con Joni.
- **Evidencia:** Full Access y Send As separados; mensaje recibido si la prueba lo confirma.
- [Documentación oficial: Buzones compartidos](https://learn.microsoft.com/en-us/exchange/collaboration/shared-mailboxes/create-shared-mailboxes).

### Paso 7 — Retirar delegaciones (Acción alternativa)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation.
- **En pantalla:** Quita solamente a Diego de Full Access y Send As; vuelve a comprobar ambos paneles tras propagación. No elimines el buzón.
- **Evidencia:** Ambas asignaciones directas de Diego ausentes.
- [Documentación oficial: Buzones compartidos](https://learn.microsoft.com/en-us/exchange/collaboration/shared-mailboxes/create-shared-mailboxes).
