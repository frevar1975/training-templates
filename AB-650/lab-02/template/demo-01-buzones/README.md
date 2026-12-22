# AB-650 · Demo 02.01 — Buzón compartido, delegación y evidencia

**Guía didáctica de 30–45 minutos de trabajo activo + propagación de Exchange.** No es el Lab 2 oficial completo: es una práctica reproducible de buzón compartido (parte de colaboración).

## Problema → solución → demo

Training Support necesita atender consultas con una dirección común. El administrador crea un recurso compartido de Exchange. Diego opera con su propia identidad: no recibe una contraseña del buzón común. Joni verifica el envío. Se contrastan las dos concesiones independientes y se cierra la operación con evidencia de transporte.

| Escenario conceptual (sin acceso indirecto) | Abrir y leer | Enviar como Training Support |
|---|---|---|
| Ningún permiso | No | No |
| FullAccess únicamente | Sí | No |
| SendAs únicamente | No | Sí |
| Ambos | Sí | Sí |

La asignación administrativa no equivale a acceso efectivo; el acceso requiere además aprovisionamiento, propagación, identidad correcta y salud del servicio. En producción, aplica mínimo privilegio, auditoría y roles apropiados. No habilites el inicio directo del recurso.

## Cómo utilizar esta guía

Abre el `index.html` principal del curso y selecciona **Lab 2 → Demo 02.01 — Buzones compartidos y delegación**. El menú lateral mantiene disponibles las otras 19 demos; esta guía es parte del índice único, no una presentación separada.

- **Alternativa gráfica: portal.** Los pasos de Microsoft 365 admin center, Exchange admin center y Outlook Web bastan para realizar y repetir el ejercicio sin scripts. Algunas propiedades técnicas (GUID, ItemCount) se ven con PowerShell si deseas evidencia adicional.
- **Ruta principal: PowerShell.** Usa Windows PowerShell 5.1 x64 y una consola limpia exclusivamente para Exchange Online. Las pruebas finales de acceso, envío y recepción se hacen como los usuarios en Outlook Web, no como administrador.
- En la página HTML los comandos nativos de Exchange aparecen siempre visibles, con explicación de parámetros, y el botón Copiar incluye las variables de esta ejecución. Al final de cada paso abre **Alternativa gráfica** para ver la misma operación en el portal. **Automatización opcional** muestra los atajos del script auxiliar para repetir la demo. Ejecuta solo una alternativa de escritura.
- No uses usuarios de producción, destinatarios externos ni mensajes reales. No almacenes contraseñas. El buzón compartido debe permanecer bloqueado para inicio directo.
- Las escrituras con PowerShell verifican un buzón marcado de la demo. El script auxiliar trabaja exclusivamente con alias y SMTP exactos, tipo SharedMailbox y marca CustomAttribute15=AB650-Lab2-Demo02.1. No adopta otros buzones automáticamente. Si creaste por portal y quieres migrar después a los scripts, usa RegisterPortal solo para el objeto dedicado, atributo vacío y confirmación explícita; si prefieres portal, no necesitas registrar la marca.
- Los estados de progreso de la página se guardan localmente si el navegador permite almacenamiento. Son marcas del instructor, no confirmación automática del tenant.

## Identidades y ejecución

| Actor | Función |
|---|---|
| Administrador autorizado | Crear/reutilizar buzón, asignar permisos y examinar trazas |
| DiegoS@<tenant>.onmicrosoft.com | Delegado de prueba |
| JoniS@<tenant>.onmicrosoft.com | Destinataria de prueba |
| ab650-training-support@<tenant>.onmicrosoft.com | Buzón compartido único, no se inicia sesión como él |

En el HTML aplica el dominio y, si usas PowerShell, la carpeta local de esta demo. Se crean comandos personalizados. El asunto AB650-0201-<RunId> debe ser único por ejecución y coincidir exactamente en Outlook y Message Trace.

En la ruta manual de PowerShell, inicia en la carpeta que contiene index.html y scripts/Invoke-SharedMailboxDemo.ps1. Mantén la misma consola entre los pasos. Establece variables así:

~~~powershell
$tenant = (Read-Host 'Dominio real del tenant de laboratorio').Trim()
if ($tenant -notmatch '^[a-zA-Z0-9][a-zA-Z0-9-]*\.onmicrosoft\.com$' -or $tenant -match '^(tu-tenant|yourtenant|tenant)\.') { throw 'Dominio no valido.' }
$shared = "ab650-training-support@$tenant"
$delegate = "DiegoS@$tenant"
$recipient = "JoniS@$tenant"
$runId = (Get-Date -Format yyyyMMdd-HHmmss) + '-' + ([guid]::NewGuid().ToString('N').Substring(0,4))
$subject = "AB650-0201-$runId"
$demoRoot = (Get-Location).Path
if (!(Test-Path -LiteralPath (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -PathType Leaf)) { throw 'Abre primero la carpeta de la demo.' }
$subject
~~~

No vuelvas a generar RunId entre el envío y la consulta de Message Trace.

## Paso 1. Preparación y conexión

**Por qué:** Separar el administrador, el delegado y el receptor evita confundir permisos administrativos con acceso de usuario. No uses la cuenta del buzón compartido para iniciar sesión.

### Acciones comunes
- Usa un tenant de laboratorio autorizado. Diego y Joni deben tener buzones de usuario operativos y licencia de Exchange Online.
- Abre ventanas InPrivate separadas para Diego y Joni. Mantén al administrador en otra sesión; no compartas credenciales.
- PowerShell es la demostración principal. El portal muestra la operación equivalente; no hagas dos veces la misma modificación.

### Ruta principal: PowerShell — comandos nativos
#### 1. Validar requisitos locales

Comprueba PowerShell, .NET y ExchangeOnlineManagement antes de conectar. El validador no cambia el tenant.

~~~powershell
& (Join-Path $demoRoot '..\..\..\Test-DemoRequisitos.ps1') -Demo '02.01'
if ($LASTEXITCODE -ne 0) { throw 'Resuelve los requisitos antes de conectar.' }
~~~

#### 2. Instalar faltantes (solo si el validador lo indica y autorizas la instalación)

Ejecuta únicamente cuando falte algún requisito. Después, vuelve a ejecutar la validación.

~~~powershell
& (Join-Path $demoRoot '..\..\..\Test-DemoRequisitos.ps1') -Demo '02.01' -Instalar
~~~

#### 3. Conectar en Windows PowerShell 5.1 x64 limpio

Import-Module carga el cliente; Connect-ExchangeOnline autentica al administrador; Get-AcceptedDomain comprueba que elegiste el tenant correcto.

~~~powershell
$admin = (Read-Host 'UPN del administrador autorizado').Trim()
Import-Module ExchangeOnlineManagement -MinimumVersion 3.11.1 -ErrorAction Stop
Connect-ExchangeOnline -UserPrincipalName $admin -ShowBanner:$false -ErrorAction Stop
Get-ConnectionInformation | Select-Object UserPrincipalName,ConnectionId,State
Get-AcceptedDomain -Identity $tenant
Get-Mailbox -Identity $delegate | Format-List DisplayName,RecipientTypeDetails
Get-Mailbox -Identity $recipient | Format-List DisplayName,RecipientTypeDetails
~~~


**Evidencia esperada:** Dos UserMailbox y una conexión administrativa al tenant correcto. Validador local [OK] (solo ruta PowerShell).

**Riesgos / errores comunes:** No mezcles Graph, Teams y Exchange en una consola con conflictos de módulos. Si aparece WithBroker/MissingMethodException, abre powershell.exe -NoProfile; si WAM falla, comprueba si Connect-ExchangeOnline admite -DisableWAM antes de usarlo. No desactives MFA.

### Alternativa gráfica: Portal
1. Abre Microsoft 365 admin center → Users → Active users. Comprueba que DiegoS y JoniS existen y tienen licencia de Exchange Online.
2. Abre Exchange admin center → Recipients → Mailboxes. Confirma que ambos son buzones de usuario y que tienes permisos de administración de Exchange.
3. Si ya completaste una ejecución, ve al paso Reiniciar antes de intentar la prueba negativa.


[Exchange admin center](https://admin.exchange.microsoft.com) · [Microsoft 365 admin center](https://admin.cloud.microsoft) · [Conectar Exchange PowerShell](https://learn.microsoft.com/powershell/exchange/connect-to-exchange-online-powershell)

## Paso 2. Crear o reutilizar el buzón compartido

**Por qué:** El buzón común es un recurso de Exchange, no una identidad para iniciar sesión. Se conserva entre ejecuciones para evitar duplicados y esperas de aprovisionamiento.

### Acciones comunes
- Nombre: AB650 Training Support. Alias: ab650-training-support. SMTP: ab650-training-support@<tenant>.onmicrosoft.com.
- Antes de conceder permisos, verifica en Microsoft 365 admin center → Users → Active users → AB650 Training Support → Block sign-in que el inicio de sesión del recurso esté bloqueado. No cambies la contraseña ni licencias del buzón.
- Si existe un objeto con ese alias que no pertenece al ejercicio, detente. No lo borres ni lo conviertas.

### Ruta principal: PowerShell — comandos nativos
#### 1. Consultar si el alias ya existe

Get-Mailbox con -Filter busca el recurso por alias y devuelve sus propiedades. Si no existe, no aparecerá una fila.

~~~powershell
Get-Mailbox -Filter "Alias -eq 'ab650-training-support'" -ErrorAction Stop |
    Format-List DisplayName,Alias,PrimarySmtpAddress,RecipientTypeDetails,CustomAttribute15
~~~

#### 2. Crear el buzón compartido con New-Mailbox (si no existe)

-Shared crea el tipo correcto; -Name identifica el objeto; -DisplayName aparece en Outlook; -Alias y -PrimarySmtpAddress determinan su dirección. Set-Mailbox deja una marca exclusiva de la demo para proteger las operaciones repetidas.

~~~powershell
$null = Get-AcceptedDomain -Identity $tenant -ErrorAction Stop
$found = @(Get-Mailbox -Filter "Alias -eq 'ab650-training-support'" -ErrorAction Stop)
if ($found.Count -gt 1) { throw 'Alias ambiguo. Detener.' }
if ($found.Count -eq 0) {
    if (Get-Recipient -Identity $shared -ErrorAction SilentlyContinue) {
        throw 'La direccion ya existe. Detener.'
    }
    if ((Read-Host "CREAR el buzon de laboratorio $shared") -cne 'CREAR') { throw 'Cancelado.' }
    New-Mailbox -Shared -Name 'AB650-Training-Support' -DisplayName 'AB650 Training Support' -Alias 'ab650-training-support' -PrimarySmtpAddress $shared -ErrorAction Stop
    Set-Mailbox -Identity $shared -CustomAttribute15 'AB650-Lab2-Demo02.1' -ErrorAction Stop
} else {
    $box = $found[0]
    if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or $box.PrimarySmtpAddress.ToString() -ne $shared) {
        throw 'El objeto existe pero no coincide con el laboratorio.'
    }
    if ($box.CustomAttribute15 -ne 'AB650-Lab2-Demo02.1') {
        Write-Warning 'Buzon sin marca: revisa y registra solo si pertenece a esta demo.'
    } else {
        Write-Host '[OK] Buzon de laboratorio existente: se reutiliza.'
    }
}
~~~

#### 3. Verificar propiedades del buzón

Confirma SharedMailbox, dirección, visibilidad y marca. No confundas el objeto existente con un buzón operativo de otro ejercicio.

~~~powershell
$mbx = Get-Mailbox -Identity $shared
$mbx | Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails,HiddenFromAddressListsEnabled,CustomAttribute15
~~~

#### 4. Comprobar o registrar la marca del buzón (reutilizable)

Si CustomAttribute15 ya es AB650-Lab2-Demo02.1, muestra [OK] y no modifica nada. Solo solicita REGISTRAR si la marca está vacía y el objeto coincide con el buzón de la demo. Si existe otra marca, detiene la operación para proteger el recurso.

~~~powershell
$null = Get-AcceptedDomain -Identity $tenant -ErrorAction Stop
$box = Get-Mailbox -Identity $shared -ErrorAction Stop
$mark = 'AB650-Lab2-Demo02.1'
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or
    $box.PrimarySmtpAddress.ToString() -ne $shared -or
    $box.Alias -ne 'ab650-training-support') {
    throw 'El objeto no coincide con el buzon compartido de la demo.'
}
if ($box.CustomAttribute15 -eq $mark) {
    Write-Host '[OK] Buzon ya registrado. No se realizan cambios.' -ForegroundColor Green
} elseif ($box.CustomAttribute15) {
    throw 'El buzon tiene otra marca. No se modifica.'
} elseif ($box.DisplayName -ne 'AB650 Training Support') {
    throw 'El nombre no coincide con el buzon de la demo. No se registra.'
} else {
    $box | Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails,CustomAttribute15
    Get-MailboxPermission -Identity $shared | Format-Table User,AccessRights,Deny,IsInherited
    Get-RecipientPermission -Identity $shared | Format-Table Trustee,AccessRights
    if ((Read-Host 'REGISTRAR solo si confirmas que es el buzon dedicado de esta demo') -cne 'REGISTRAR') {
        throw 'Cancelado.'
    }
    Set-Mailbox -Identity $shared -CustomAttribute15 $mark -ErrorAction Stop
    Write-Host '[OK] Marca asignada. Verifica las propiedades del buzon.' -ForegroundColor Green
}
Get-Mailbox -Identity $shared | Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails,CustomAttribute15
~~~


**Evidencia esperada:** SharedMailbox, SMTP exacto, visible y bloqueado para inicio de sesión directo. El script exige marca AB650-Lab2-Demo02.1; una ruta enteramente gráfica no necesita esa marca.

**Riesgos / errores comunes:** Una marca AB650-Lab2-Demo02.1 existente es el resultado esperado, no un error. Si la marca está vacía y el buzón es el dedicado a esta demo, registra tras revisar propiedad y permisos. Nunca sobrescribas otra marca ni adoptes un buzón operativo. También puedes usar RegisterPortal como alternativa.

### Alternativa gráfica: Portal
1. Exchange admin center → Recipients → Mailboxes → Add a shared mailbox.
2. Completa nombre, alias y dirección exacta; crea solo si no existe. Si ya existe, abre sus detalles y verifica el tipo Shared mailbox.
3. No agregues miembros durante la creación. Comprueba que el recurso no está oculto de las listas de direcciones y que el inicio directo está bloqueado (Microsoft 365 admin center).

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Preparar solo si falta; reutilizar si ya existe

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action Prepare
~~~

#### Solo si lo creaste por portal y quieres usar después el script: registro explícito

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action RegisterPortal
~~~

[Crear buzón compartido](https://learn.microsoft.com/exchange/collaboration-exo/shared-mailboxes) · [Buzones compartidos y bloqueo de inicio](https://learn.microsoft.com/microsoft-365/admin/email/about-shared-mailboxes)

## Paso 3. Línea base: comprobar permisos antes del cambio

**Por qué:** El punto de partida reproducible es que Diego no tenga FullAccess ni SendAs directos. Una entrada directa no representa necesariamente todos los permisos efectivos del usuario.

### Acciones comunes
- Si Diego ya tiene algún permiso directo de una ejecución anterior, ejecuta primero el paso Reiniciar y vuelve aquí.
- Revisa si hay grupos u otras asignaciones que otorguen acceso indirecto. Si existen, no las elimines automáticamente; registra el escenario y no declares una prueba negativa concluyente.
- Como Diego, una prueba de apertura del buzón sin permisos debería fallar si no existe acceso indirecto. No intentes iniciar sesión usando la cuenta compartida.

### Ruta principal: PowerShell — comandos nativos
#### 1. Inventario de permisos (solo lectura)

Consulta las ACL completas y las asignaciones SendAs. SELF es una entrada del sistema, no el permiso de Diego.

~~~powershell
Get-MailboxPermission -Identity $shared |
    Format-Table User,AccessRights,Deny,IsInherited -AutoSize
Get-RecipientPermission -Identity $shared |
    Format-Table Trustee,AccessRights,IsInherited -AutoSize
~~~

#### 2. Filtrar solo las asignaciones de Diego

-User selecciona el delegado en la ACL del buzón y -Trustee selecciona el delegado en permisos de destinatario. Antes del ejercicio, no debe existir una concesión directa.

~~~powershell
Get-MailboxPermission -Identity $shared -User $delegate |
    Format-List User,AccessRights,Deny,IsInherited
Get-RecipientPermission -Identity $shared -Trustee $delegate |
    Format-List Trustee,AccessRights,IsInherited
~~~


**Evidencia esperada:** FullAccessDirect=False y SendAsDirect=False para Diego. Si las condiciones se cumplen, la prueba de apertura sin permisos falla.

**Riesgos / errores comunes:** No borres las entradas NT AUTHORITY\SELF ni permisos heredados. Este lab no resetea políticas ni grupos de terceros.

### Alternativa gráfica: Portal
1. Exchange admin center → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation.
2. Inspecciona Read and manage (Full Access) y Send as. Diego no debe estar asignado directamente a ninguno antes de la práctica.
3. Registra los usuarios/grupos que aparezcan. No elimines permisos de terceros.

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Consultar estado de las delegaciones

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action Status
~~~

[Delegación de buzones](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-permissions-for-recipients)

## Paso 4. Conceder únicamente FullAccess

**Por qué:** FullAccess permite abrir y manejar las carpetas del buzón; todavía no habilita el envío como el buzón. Es el control para probar de manera separada.

### Acciones comunes
- Confirma que el inicio de sesión directo del buzón sigue bloqueado. No asignes SendAs todavía.
- La asignación debe ser directa para Diego, con Deny=False. Dale tiempo a Exchange para propagar el cambio antes de juzgar la prueba funcional.

### Ruta principal: PowerShell — comandos nativos
#### 1. Asignar FullAccess con Add-MailboxPermission

-Identity es el buzón, -User es Diego, -AccessRights FullAccess permite abrir y gestionar el contenido; -AutoMapping:$false evita depender del automapeo. La comprobación previa evita duplicar el permiso.

~~~powershell
$null = Get-AcceptedDomain -Identity $tenant -ErrorAction Stop
$box = Get-Mailbox -Identity $shared -ErrorAction Stop
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or
    $box.PrimarySmtpAddress.ToString() -ne $shared -or
    $box.Alias -ne 'ab650-training-support' -or
    $box.CustomAttribute15 -ne 'AB650-Lab2-Demo02.1') {
    throw 'No es el buzon marcado del laboratorio. Revisa el paso 02.'
}
$null = Get-Mailbox -Identity $delegate -ErrorAction Stop
$entries = @(Get-MailboxPermission -Identity $shared -User $delegate -ErrorAction Stop)
if (@($entries | Where-Object { $_.AccessRights -contains 'FullAccess' -and $_.Deny }).Count) {
    throw 'Existe una denegacion; revisar sin modificar.'
}
$directFull = @($entries | Where-Object {
    $_.AccessRights -contains 'FullAccess' -and !$_.Deny -and !$_.IsInherited
})
if ($directFull.Count) {
    Write-Host '[OK] FullAccess ya existe; no se duplica.'
} else {
    if ((Read-Host 'FULLACCESS para confirmar la concesion a Diego') -cne 'FULLACCESS') { throw 'Cancelado.' }
    Add-MailboxPermission -Identity $shared -User $delegate -AccessRights FullAccess -InheritanceType All -AutoMapping:$false -ErrorAction Stop
}
~~~

#### 2. Comprobar permiso directo

Valida FullAccess con Deny=False e IsInherited=False. SendAs debe continuar ausente.

~~~powershell
Get-MailboxPermission -Identity $shared -User $delegate |
    Format-List User,AccessRights,Deny,IsInherited
Get-RecipientPermission -Identity $shared -Trustee $delegate |
    Format-List Trustee,AccessRights
~~~


**Evidencia esperada:** FullAccessDirect=True, SendAsDirect=False. FullAccess con Deny=False e IsInherited=False.

**Riesgos / errores comunes:** PowerShell configura AutoMapping=false para esta demo. El automapeo es una comodidad de Outlook de escritorio, no una prueba de acceso efectivo en Outlook Web.

### Alternativa gráfica: Portal
1. Exchange admin center → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation.
2. En Read and manage (Full Access) pulsa Edit, Add members, selecciona Diego Siciliani, Save y Confirm.
3. Vuelve a abrir Mailbox delegation: Diego figura en Full Access, no en Send as.

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Otorgar FullAccess con confirmación y sin duplicados

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action FullAccess
~~~

[Permisos de destinatarios](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-permissions-for-recipients)

## Paso 5. Probar FullAccess desde Outlook Web

**Por qué:** La prueba decisiva de FullAccess es poder abrir y leer el contenido como Diego, no solo visualizar la asignación administrativa.

### Acciones comunes
- Abre una ventana InPrivate nueva → Outlook Web → inicia sesión como DiegoS (DiegoS@<tenant>.onmicrosoft.com).
- Método A: foto de perfil → Abrir otro buzón / Open another mailbox → ab650-training-support@<tenant>.onmicrosoft.com → Abrir.
- Método B si el anterior falla: desde el árbol de carpetas, clic derecho en Carpetas o Compartido conmigo → Agregar carpeta o buzón compartido → ab650-training-support@<tenant>.onmicrosoft.com. Expande y abre Bandeja de entrada.
- Registra si puedes abrir las carpetas. Si aparece 500 AccessDeniedException, no recrees el buzón: abre el paso de diagnóstico.

### Ruta principal: PowerShell — comandos nativos
#### 1. Verificar configuración sin modificar nada (no sustituye la prueba en Outlook)

Get-CASMailbox confirma si Outlook Web está habilitado. Los permisos en el directorio no sustituyen la prueba funcional de apertura.

~~~powershell
Get-MailboxPermission -Identity $shared -User $delegate |
    Format-List User,AccessRights,Deny,IsInherited
Get-CASMailbox -Identity $shared | Format-List OWAEnabled
~~~


**Evidencia esperada:** Diego puede expandir y abrir el buzón. Si en la línea base SendAs estaba ausente, aún no debería poder enviar con la identidad compartida.

**Riesgos / errores comunes:** Que aparezca el nombre del buzón en el árbol no prueba acceso. Si no abre, espera propagación, usa sesión limpia y diagnostica.

### Alternativa gráfica: Portal
1. La prueba es funcional desde Outlook, idéntica para ambas rutas. Registra una evidencia de la bandeja de entrada o de una carpeta abierta como Diego.


[Outlook Web](https://outlook.office.com) · [Abrir un buzón compartido](https://support.microsoft.com/en-us/outlook/sharing/open-and-use-a-shared-mailbox-in-outlook)

## Paso 6. Conceder SendAs

**Por qué:** SendAs permite enviar con la identidad del buzón común. Es independiente de FullAccess. El remitente que ve Joni debe ser Training Support.

### Acciones comunes
- Verifica la línea base de SendAs antes de concederlo. Si quieres mostrar una prueba negativa, intenta enviar desde Diego como Training Support antes de esta asignación, con asunto AB650-0201-<RunId>-NEG; no uses ese asunto para la prueba positiva.
- Evita usar Send on behalf: mostraría al delegado en representación del buzón. Mantén el alcance únicamente a Diego.

### Ruta principal: PowerShell — comandos nativos
#### 1. Asignar SendAs con Add-RecipientPermission

-Trustee identifica al usuario que enviará como el buzón; -AccessRights SendAs hace que el destinatario vea el buzón compartido como remitente. El comando no concede acceso a las carpetas.

~~~powershell
$null = Get-AcceptedDomain -Identity $tenant -ErrorAction Stop
$box = Get-Mailbox -Identity $shared -ErrorAction Stop
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or
    $box.PrimarySmtpAddress.ToString() -ne $shared -or
    $box.Alias -ne 'ab650-training-support' -or
    $box.CustomAttribute15 -ne 'AB650-Lab2-Demo02.1') {
    throw 'No es el buzon marcado del laboratorio. Revisa el paso 02.'
}
$null = Get-Mailbox -Identity $delegate -ErrorAction Stop
$directSend = @(Get-RecipientPermission -Identity $shared -Trustee $delegate -ErrorAction Stop |
    Where-Object { $_.AccessRights -contains 'SendAs' -and !$_.IsInherited -and
        ($null -eq $_.AccessControlType -or $_.AccessControlType -eq 'Allow') })
if ($directSend.Count) {
    Write-Host '[OK] SendAs ya existe; no se duplica.'
} else {
    if ((Read-Host 'SENDAS para confirmar la concesion a Diego') -cne 'SENDAS') { throw 'Cancelado.' }
    Add-RecipientPermission -Identity $shared -Trustee $delegate -AccessRights SendAs -ErrorAction Stop
}
~~~

#### 2. Comprobar las dos asignaciones

Confirma por separado las dos asignaciones. FullAccess y SendAs no son equivalentes.

~~~powershell
Get-MailboxPermission -Identity $shared -User $delegate | Format-List User,AccessRights,Deny,IsInherited
Get-RecipientPermission -Identity $shared -Trustee $delegate | Format-List Trustee,AccessRights
~~~


**Evidencia esperada:** SendAsDirect=True y FullAccessDirect=True. Ambos son permisos de delegado independientes.

**Riesgos / errores comunes:** No se debe confundir SendAs con envío delegado SendOnBehalf. La configuración no demuestra todavía la entrega. Si se acaba de otorgar, espera propagación.

### Alternativa gráfica: Portal
1. Exchange admin center → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation.
2. En Send as pulsa Edit → Add members → Diego Siciliani → Save → Confirm.
3. Comprueba que Diego figura en Full Access y Send as.

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Otorgar SendAs con confirmación y sin duplicados

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action SendAs
~~~

[Permisos Full Access, Send As y Send on Behalf](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-permissions-for-recipients)

## Paso 7. Enviar y recibir un mensaje de esta ejecución

**Por qué:** Una prueba de envío debe tener un asunto inequívoco. Se conserva el historial de mensajes para poder hacer el laboratorio muchas veces sin borrar información.

### Acciones comunes
- Como Diego, abre Outlook Web → Correo nuevo → Opciones → Mostrar De. Si el campo no se muestra, busca la opción de mostrarlo en el menú de composición.
- En De, selecciona Otra dirección de correo electrónico → ab650-training-support@<tenant>.onmicrosoft.com. En Para escribe JoniS@<tenant>.onmicrosoft.com.
- Asunto exacto: AB650-0201-<RunId>. Cuerpo: Mensaje de prueba AB-650 Demo 02.01, sin información real ni adjuntos. Envía una sola vez.
- Abre otra sesión InPrivate como Joni. Busca el asunto exacto, abre el mensaje y verifica que De corresponde a ab650-training-support@<tenant>.onmicrosoft.com, no a Diego.

### Ruta principal: PowerShell — comandos nativos
#### 1. Generar y mostrar los datos de prueba (no envía correo)

Muestra los valores para copiar en Outlook. La prueba se ejecuta como Diego, no desde la sesión administrativa.

~~~powershell
Write-Host "From: $shared"
Write-Host "To: $recipient"
Write-Host "Subject: $subject"
~~~


**Evidencia esperada:** En la sesión de Joni, el mensaje de la ejecución actual está recibido y el campo De contiene AB650 Training Support.

**Riesgos / errores comunes:** No uses SMTP directo ni scripts de envío como administrador: eso no probaría que Diego ejerció SendAs. No envíes fuera del tenant.

### Alternativa gráfica: Portal
1. La prueba se realiza en Outlook Web, sin credenciales del buzón compartido. Registra la vista del destinatario y el asunto exacto.


[Outlook Web](https://outlook.office.com)

## Paso 8. Demostrar entrega con Message Trace

**Por qué:** La traza permite separar una entrega real de un elemento en Enviados. Filtrar por remitente, destinatario y asunto único evita atribuir mensajes antiguos a la ejecución de hoy.

### Acciones comunes
- No vuelvas a enviar automáticamente si la traza todavía no aparece; puede tardar en indexarse. Refresca después de unos minutos.
- Delivered significa entrega de transporte. No identifica por sí solo al actor que envió y no demuestra que se pueda abrir el buzón. Contrasta con la prueba visual como Diego y Joni.

### Ruta principal: PowerShell — comandos nativos
#### 1. Message Trace V2 — consulta directa

Filtra por remitente, destinatario, ventana de una hora y asunto único. Delivered demuestra entrega de transporte de esta ejecución.

~~~powershell
$end = Get-Date
Get-MessageTraceV2 `
    -SenderAddress $shared `
    -RecipientAddress $recipient `
    -StartDate ($end.AddHours(-1)) `
    -EndDate $end |
    Where-Object { $_.Subject -eq $subject } |
    Format-Table Received,SenderAddress,RecipientAddress,Subject,Status -AutoSize
~~~


**Evidencia esperada:** Una fila del asunto de esta ejecución con SenderAddress = Training Support, RecipientAddress = Joni y Status = Delivered. Si Pending, espera; Failed requiere investigar detalle.

**Riesgos / errores comunes:** Si no hay filas, confirma hora, dirección, asunto exacto y permisos de administración de trazas. No utilices una fila histórica ni sin asunto como evidencia de una ejecución nueva.

### Alternativa gráfica: Portal
1. Exchange admin center → Mail flow → Message trace → Start a trace.
2. Remitente: ab650-training-support@<tenant>.onmicrosoft.com. Destinatario: JoniS@<tenant>.onmicrosoft.com. Rango: última hora o intervalo de la prueba.
3. Ejecuta la búsqueda, identifica el asunto AB650-0201-<RunId>, revisa Status. Abre el detalle del mensaje para inspeccionar los eventos y el destinatario.

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Consulta reproducible desde el script

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action Trace -RunId $runId
~~~

[Message trace en EAC](https://learn.microsoft.com/exchange/monitoring/trace-an-email-message/message-trace-modern-eac) · [Get-MessageTraceV2](https://learn.microsoft.com/powershell/module/exchange/get-messagetracev2)

## Paso 9. Diagnosticar error 500 / AccessDenied

**Por qué:** Incidencia real del 22/12/2026: el buzón aparecía en Outlook, pero no abría. FullAccess y SendAs estaban configurados, OWA habilitado, buzón visible y estadística disponible. El diagnóstico Recipient no detectó problemas. Después de reasignar FullAccess, esperar y abrir una sesión nueva, el acceso funcionó; no se aisló la causa exacta.

### Acciones comunes
- Primero conserva la evidencia: BootResult accessDenied, AccessDeniedException, hora y Request ID (no publiques identificadores de sesión ni capturas con datos reales).
- Verifica identidad Diego, SMTP del buzón, pertenencia y sesión limpia. No pruebes usando la cuenta compartida.
- Si los permisos y propiedades son correctos, revisa Service health y realiza Recipient Diagnostic en Exchange admin center → Troubleshoot → Diagnostics → Recipient. Indica el SMTP del buzón.
- Solo después de confirmar que el buzón es de laboratorio y que la espera/sesión limpia no resolvieron el problema, considera reasignar exclusivamente FullAccess de Diego. La retirada interrumpe temporalmente su acceso; no modifica SendAs. Espera la propagación y vuelve a probar.

### Ruta principal: PowerShell — comandos nativos
#### 1. Lectura de propiedades, permisos y estado del almacén

Get-Mailbox comprueba el tipo y la visibilidad, Get-CASMailbox el acceso OWA y Get-MailboxStatistics la existencia del almacén. Las dos consultas de permisos verifican las delegaciones.

~~~powershell
$mbx = Get-Mailbox -Identity $shared
$mbx | Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails,HiddenFromAddressListsEnabled
Get-MailboxPermission -Identity $shared | Format-Table User,AccessRights,Deny,IsInherited
Get-RecipientPermission -Identity $shared -Trustee $delegate | Format-List Trustee,AccessRights
Get-CASMailbox -Identity $shared | Format-List OWAEnabled
Get-MailboxStatistics -Identity $shared | Format-List DisplayName,MailboxGuid,ItemCount
~~~

#### 2. Reparar FullAccess con Remove-MailboxPermission y Add-MailboxPermission (solo ante incidencia)

Reproduce la reasignación que usamos durante la clase: retira y restaura exclusivamente FullAccess directo de Diego, preservando SendAs. Si Add falla, restaura el permiso antes de seguir.

~~~powershell
$box = Get-Mailbox -Identity $shared -ErrorAction Stop
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or $box.PrimarySmtpAddress.ToString() -ne $shared -or $box.CustomAttribute15 -ne 'AB650-Lab2-Demo02.1') { throw 'Objeto no validado como buzón de esta demo.' }
$entries = @(Get-MailboxPermission -Identity $shared -User $delegate -ErrorAction Stop)
if (@($entries | Where-Object { $_.AccessRights -contains 'FullAccess' -and $_.Deny }).Count) { throw 'Existe una denegación; revisar sin modificar.' }
if (!($entries | Where-Object { $_.AccessRights -contains 'FullAccess' -and !$_.Deny -and !$_.IsInherited })) { throw 'No hay FullAccess directo que reparar.' }
if ((Read-Host 'REPARAR para retirar y restaurar SOLO FullAccess de Diego') -cne 'REPARAR') { throw 'Cancelado.' }
Remove-MailboxPermission -Identity $shared -User $delegate -AccessRights FullAccess -InheritanceType All -Confirm:$false -ErrorAction Stop
try {
    Add-MailboxPermission -Identity $shared -User $delegate -AccessRights FullAccess -InheritanceType All -AutoMapping:$false -ErrorAction Stop
} catch {
    Write-Warning 'FullAccess se retiro; la restauracion fallo. Verifica y restaura antes de continuar.'
    throw
}
~~~

#### 3. Comprobar tras la reparación

Comprueba ambos permisos después de reparar. Espera propagación antes de reabrir el buzón en una nueva sesión.

~~~powershell
Get-MailboxPermission -Identity $shared -User $delegate | Format-List User,AccessRights,Deny,IsInherited
Get-RecipientPermission -Identity $shared -Trustee $delegate | Format-List Trustee,AccessRights
~~~


**Evidencia esperada:** SharedMailbox, HiddenFromAddressListsEnabled=False, OWAEnabled=True, GUID válido, permisos correctos. La prueba funcional requiere abrir el buzón. Si el servicio no ha propagado, registra PENDIENTE.

**Riesgos / errores comunes:** No retires licencias, no borres el objeto, no elimines entradas SELF y no deshabilites MFA. No repitas reasignaciones sucesivas. La experiencia observada no demuestra que la reasignación fuera la única causa. Si la retirada manual funciona y el nuevo Add falla, restaura específicamente FullAccess con el bloque Add-MailboxPermission del paso 4 o la acción FullAccess tras revisar el error. No vuelvas a retirar otros permisos.

### Alternativa gráfica: Portal
1. Recipients → Mailboxes → AB650 Training Support: verifica el tipo SharedMailbox, dirección, que no está oculto y sus dos delegaciones.
2. En los detalles del buzón, revisa Manage email apps / administración de aplicaciones de correo si aparece; confirma Outlook on the web habilitado. Recipient Diagnostic aporta evidencia del aprovisionamiento. Si el portal no expone MailboxGuid o ItemCount, usa la lectura PowerShell opcional; no cambies la configuración solo para mostrarla.
3. Exchange admin center → Troubleshoot → Diagnostics → Recipient. Ejecuta el diagnóstico con ab650-training-support@<tenant>.onmicrosoft.com; Microsoft 365 admin center → Health → Service health.
4. Si procede la reparación y estás autorizado: Mailbox delegation → Read and manage → quitar SOLO Diego → Guardar; volver a agregar Diego → Guardar. No retires Send as ni otras asignaciones.
5. Cierra todas las ventanas de Diego. Abre una InPrivate nueva y prueba Abrir otro buzón. Si persiste, documenta y escala a soporte, sin recrear el buzón.

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Diagnóstico consolidado de solo lectura

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action Diagnostics
~~~

#### Reasignar FullAccess (opcional, únicamente ante incidencia confirmada)

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action RepairFullAccess
~~~

[Diagnósticos de Exchange](https://learn.microsoft.com/troubleshoot/exchange/administration/self-help-diagnostics) · [Propagación de cambios en Exchange](https://learn.microsoft.com/troubleshoot/exchange/user-and-shared-mailboxes/delays-provision-mailbox-sync-changes) · [Estado del servicio](https://admin.cloud.microsoft/#/servicehealth)

## Paso 10. Reiniciar el escenario y dejarlo listo para repetir

**Por qué:** Un lab reproducible conserva el recurso y elimina únicamente los cambios específicos de esta demo. Una nueva ejecución usa otro asunto para separar la evidencia.

### Acciones comunes
- Registra evidencia de FullAccess, SendAs, recepción y Message Trace antes del reinicio.
- Conserva el buzón, sus mensajes, cuentas y licencias. No borres entradas del sistema ni permisos de terceros.
- Cierra Outlook de Diego y Joni. Espera la propagación de la retirada. Comprueba la línea base directamente; si Diego aún abre por acceso indirecto, registra que la prueba negativa no es válida.
- Pulsa Nueva ejecución para generar otro asunto único y reiniciar las marcas de progreso locales. Vuelve a Línea base → FullAccess → SendAs → Entrega.

### Ruta principal: PowerShell — comandos nativos
#### 1. Reiniciar con Remove-RecipientPermission y Remove-MailboxPermission

Comprueba que las concesiones sean directas y pertenezcan a Diego. Revoca exclusivamente esas dos asignaciones si existen, con una confirmación REINICIAR. No borra recursos ni mensajes.

~~~powershell
$null = Get-AcceptedDomain -Identity $tenant -ErrorAction Stop
$box = Get-Mailbox -Identity $shared -ErrorAction Stop
if ($box.RecipientTypeDetails -ne 'SharedMailbox' -or
    $box.PrimarySmtpAddress.ToString() -ne $shared -or
    $box.Alias -ne 'ab650-training-support' -or
    $box.CustomAttribute15 -ne 'AB650-Lab2-Demo02.1') {
    throw 'No es el buzon marcado del laboratorio. Revisa el paso 02.'
}
$null = Get-Mailbox -Identity $delegate -ErrorAction Stop
$entries = @(Get-MailboxPermission -Identity $shared -User $delegate -ErrorAction Stop)
if (@($entries | Where-Object { $_.AccessRights -contains 'FullAccess' -and $_.Deny }).Count) {
    throw 'Existe una denegacion; revisar sin modificar.'
}
$directFull = @($entries | Where-Object {
    $_.AccessRights -contains 'FullAccess' -and !$_.Deny -and !$_.IsInherited
})
$directSend = @(Get-RecipientPermission -Identity $shared -Trustee $delegate -ErrorAction Stop |
    Where-Object { $_.AccessRights -contains 'SendAs' -and !$_.IsInherited -and
        ($null -eq $_.AccessControlType -or $_.AccessControlType -eq 'Allow') })
if ((Read-Host 'REINICIAR para retirar permisos directos de Diego de este buzon') -cne 'REINICIAR') {
    throw 'Cancelado.'
}
if ($directSend.Count) {
    Remove-RecipientPermission -Identity $shared -Trustee $delegate -AccessRights SendAs -Confirm:$false -ErrorAction Stop
}
if ($directFull.Count) {
    Remove-MailboxPermission -Identity $shared -User $delegate -AccessRights FullAccess -InheritanceType All -Confirm:$false -ErrorAction Stop
}
Write-Host 'Revisa el estado; conserva el buzon y los mensajes.'
~~~

#### 2. Verificar manualmente

Los permisos directos de Diego deben estar ausentes. Comprueba el mismo MailboxGuid, sin exigir un ItemCount fijo.

~~~powershell
Get-MailboxPermission -Identity $shared -User $delegate
Get-RecipientPermission -Identity $shared -Trustee $delegate
Get-MailboxStatistics -Identity $shared | Format-List DisplayName,MailboxGuid,ItemCount
~~~


**Evidencia esperada:** FullAccessDirect=False y SendAsDirect=False. Mismo MailboxGuid, mensajes preservados. Al finalizar propagación, el acceso directo no debería funcionar sin permisos indirectos.

**Riesgos / errores comunes:** Nueva ejecución solo limpia el checklist del navegador y genera un nuevo asunto; no ejecuta Reset en Exchange. Realiza primero el reinicio administrativo.

### Alternativa gráfica: Portal
1. Exchange admin center → Recipients → Mailboxes → AB650 Training Support → Mailbox delegation.
2. En Send as retira exclusivamente Diego; guarda. En Read and manage (Full Access) retira exclusivamente Diego; guarda.
3. Confirma que Diego ya no figura directamente en ambas listas. En su Outlook Web, quita solo el acceso directo de la interfaz si existe; no elimines mensajes o carpetas del buzón.

### Automatización opcional: script reutilizable

Usa este atajo en lugar de los comandos de escritura anteriores, nunca además de ellos.

#### Reinicio con confirmación REINICIAR

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action Reset
~~~

#### Verificar que no quedan asignaciones directas

~~~powershell
& (Join-Path $demoRoot 'scripts\Invoke-SharedMailboxDemo.ps1') -Tenant $tenant -Action Status
~~~

[Administrar delegaciones](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-permissions-for-recipients)

## Evidencia real de la sesión docente (22 de diciembre de 2026)

| Comprobación observada | Resultado |
|---|---|
| FullAccess directo de Diego | True, Deny=False, IsInherited=False |
| SendAs directo de Diego | Confirmado |
| SharedMailbox, visible en listas | Confirmado; HiddenFromAddressListsEnabled=False |
| OWAEnabled | True |
| Estadísticas del buzón | GUID válido y 10 elementos en ese momento |
| Recipient Diagnostic | No detectó problemas; ubicación y estadísticas confirmadas |
| Reasignación controlada FullAccess | Exitosa; SendAs permaneció asignado |
| Message Trace V2 | Delivered desde el buzón de Training Support hacia Joni |
| Apertura posterior como Diego | El instructor confirmó que abrió correctamente |
| Vista de Joni | La traza confirmó entrega; no se dispone de una captura independiente de Joni mostrando el campo De. La guía ahora exige esta evidencia |
| Causa del error 500 | No aislada: posible retraso de propagación, sesión o sincronización. La reasignación, espera y nueva sesión precedieron al éxito |

El mensaje histórico de la sesión no tenía asunto visible en la traza. Por eso este rediseño exige asunto único en todas las nuevas ejecuciones. No interpretes el número histórico de elementos ni el resultado histórico como condición obligatoria del tenant actual.

## Checklist de repetibilidad

- [ ] Verificar que el buzón exacto es de laboratorio y conservar su GUID.
- [ ] Verificar que el inicio directo del recurso está bloqueado.
- [ ] Confirmar línea base sin FullAccess ni SendAs directos de Diego.
- [ ] Conceder solo FullAccess, probar el acceso y observar que no implica SendAs.
- [ ] Conceder SendAs; enviar a Joni con asunto único.
- [ ] Confirmar campo De desde Joni y Delivered en Message Trace.
- [ ] Guardar evidencias de la ejecución sin publicar información real.
- [ ] Retirar solo los permisos directos de Diego, comprobar línea base y esperar propagación.
- [ ] Crear nueva ejecución con otro RunId. No recrear buzón, no borrar mensajes.

El script es idempotente en creación y concesiones directas (reutiliza el buzón marcado y evita duplicados). El reinicio preserva cuentas, buzón y mensajes. Los permisos indirectos/grupos no se eliminan. Si una escritura falla, verifica Status antes de reintentar; si se interrumpe la reparación FullAccess tras retirar, restáuralo explícitamente.

**Estado de implementación:** las pruebas manuales descritas se observaron en el tenant del instructor. Esta nueva versión consolidada del script y página debe validarse en Windows/Exchange Online; no se afirma que todas las nuevas acciones automatizadas hayan sido ejecutadas.

## Fuentes oficiales

- [Shared mailboxes in Exchange Online](https://learn.microsoft.com/exchange/collaboration-exo/shared-mailboxes)
- [About shared mailboxes](https://learn.microsoft.com/microsoft-365/admin/email/about-shared-mailboxes)
- [Manage permissions for recipients](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-permissions-for-recipients)
- [Open and use a shared mailbox in Outlook](https://support.microsoft.com/en-us/outlook/sharing/open-and-use-a-shared-mailbox-in-outlook)
- [Get-MessageTraceV2](https://learn.microsoft.com/powershell/module/exchange/get-messagetracev2)
- [Message trace moderno](https://learn.microsoft.com/exchange/monitoring/trace-an-email-message/message-trace-modern-eac)
- [Exchange Online diagnostics](https://learn.microsoft.com/troubleshoot/exchange/administration/self-help-diagnostics)
- [Delays in provisioning or synchronizing changes](https://learn.microsoft.com/troubleshoot/exchange/user-and-shared-mailboxes/delays-provision-mailbox-sync-changes)
- [Lab 2 oficial de Microsoft](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/02-enable-collaboration-govern-content.html)
