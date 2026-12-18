# AB-650 · Demo 02.1 — Buzones compartidos y delegación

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

## Ejecución reutilizable

Desde la carpeta de la demo, con Exchange Online conectado en una sesión dedicada:

```powershell
$tenant = "tu-tenant.onmicrosoft.com"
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

- Conflicto PackageManagement al instalar: actualizar PowerShellGet desde PSGallery con -Scope CurrentUser -Force -AllowClobber, cerrar la sesión de PowerShell y reabrir antes de instalar ExchangeOnlineManagement.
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
