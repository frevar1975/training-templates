# AB-650 · Demo 00.5 — Auditoría con Microsoft Purview

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-00\template\demo-05-auditoria`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-AuditDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('ExchangeOnlineManagement','Microsoft.Graph.Authentication')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Usa ventanas independientes para inspección de Exchange y Graph si hay colisiones. La auditoría tarda en registrar; ausencia de resultados inmediatos no es evidencia de que esté desactivada.


Plantilla maestra reutilizable.

## Objetivo

Verificar la auditoría unificada, habilitarla únicamente si está deshabilitada y generar una carga ficticia en SharePoint para investigar la operación FileUploaded. La actividad se repite con un nombre único, sin desactivar auditoría, alterar permisos ni sobrescribir el documento del curso.

## Requisitos

- Un tenant autorizado de laboratorio, con Exchange Online, SharePoint y auditoría de Microsoft Purview según las licencias y roles aplicables.
- Windows PowerShell 5.1; módulos ExchangeOnlineManagement y Microsoft.Graph.Authentication.
- Demo 00.4 preparada: biblioteca predeterminada del sitio raíz y carpeta A365Lab/documents/finance.
- El instructor debe tener los permisos de Exchange/Purview necesarios para leer la configuración y buscar los registros (y de modificación solo al habilitar). Para la carga se requieren permisos delegados Sites.Read.All y Files.ReadWrite.All y acceso de escritura a la carpeta. No concedas estos permisos a todos los alumnos ni uses datos reales.
- El dominio indicado debe coincidir con el dominio del UPN autorizado que se emplea en la sesión de Exchange. Si el administrador utiliza otro dominio, utiliza un UPN autorizado del dominio indicado.
- Ejecuta los comandos desde esta carpeta. Si hay conflictos de módulos o de identidad, usa una sesión nueva de PowerShell. No reduzcas protecciones de autenticación.

## Abrir la guía

```powershell
Start-Process .\index.html
```

El índice central transmite el dominio al abrir la demo. Puedes editarlo en la propia guía. Los comandos no se ejecutan automáticamente.

## Ejecución repetible

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }

Get-Module -ListAvailable -Name ExchangeOnlineManagement,Microsoft.Graph.Authentication |
    Select-Object Name,Version

# Instala unicamente si falta el modulo correspondiente:
# Install-Module ExchangeOnlineManagement -Scope CurrentUser
# Install-Module Microsoft.Graph.Authentication -Scope CurrentUser

.\scripts\Invoke-AuditDemo.ps1 -TenantDomain $tenant -Stage Check
```

Si la respuesta es True, omite Enable. Solo si devuelve False y el cambio está autorizado:

```powershell
.\scripts\Invoke-AuditDemo.ps1 -TenantDomain $tenant -Stage Enable -Confirm
.\scripts\Invoke-AuditDemo.ps1 -TenantDomain $tenant -Stage Check
```

Espera a confirmar True. Nunca se deshabilita auditoría para recrear el escenario.

Antes de la clase, con la carpeta ya preparada:

```powershell
.\scripts\Invoke-AuditDemo.ps1 -TenantDomain $tenant -Stage Prepare
```

El nombre generado tiene el formato AB650-Audit-AAAAMMDD-HHMMSS-xxxxxxxx.txt. La referencia se guarda en %LOCALAPPDATA%\AB650\Audit, fuera del repositorio. No publiques archivos JSON de estado, UPN, dominios, URLs reales, tokens ni resultados de auditoría. No borres registros de auditoría. Cada carga genera un archivo nuevo y conserva los anteriores; revisa periódicamente los archivos ficticios según las reglas de retención de tu laboratorio.

En clase, o más tarde en otra sesión de PowerShell:

```powershell
.\scripts\Invoke-AuditDemo.ps1 -TenantDomain $tenant -Stage Search
```

Para seleccionar una ejecución anterior, indica su nombre exacto:

```powershell
$archivo = Read-Host "Nombre exacto del archivo de prueba"
.\scripts\Invoke-AuditDemo.ps1 -TenantDomain $tenant -Stage Search -AuditFile $archivo
```

Search usa la referencia más reciente del dominio si no se especifica el archivo, busca FileUploaded y comprueba coincidencia exacta de nombre y URL. Si no encuentra un resultado exacto, indica PENDIENTE. Puede haber latencia, filtros incompletos o diferencias de representación del objeto. Consulta de nuevo después; si persiste, revisa el intervalo, el nombre y el objeto en el portal. No interpretes cero resultados como evidencia de que la actividad no ocurrió. Microsoft no garantiza un plazo; los servicios principales normalmente tienen registros disponibles en 60–90 minutos.

El portal permite examinar los mismos campos (fecha UTC, usuario, operación, servicio y objeto). Abre [Microsoft Purview Audit](https://purview.microsoft.com/audit/auditsearch), selecciona la ventana temporal UTC, Uploaded file y el nombre exacto del archivo ficticio. No muestres eventos ajenos al ejercicio. Marca la validación como completa únicamente al localizar la evidencia.

## Solución de problemas

- Si el módulo no carga, ejecuta Import-Module ExchangeOnlineManagement -Verbose -ErrorAction Stop. Si se canceló el inicio de sesión, inténtalo otra vez. Evita mezclar sesiones de otros tenants.
- Get-AdminAuditLogConfig debe ejecutarse en Exchange Online PowerShell; su propiedad UnifiedAuditLogIngestionEnabled no es fiable en Security & Compliance PowerShell.
- Si la carga da 403, verifica el contexto delegado, los permisos de lectura/escritura y el acceso real al sitio. No cambies permisos de toda la biblioteca.
- Si falta finance, vuelve a la demo 00.4.
- Si Search devuelve cero, espera y consulta la misma ejecución. No vuelvas a generar otro archivo solo para buscar el anterior.
- El estado local usa el esquema Tenant, Archivo, FechaUTC y URL (Actor opcional). Puede reutilizar referencias de una ejecución manual con ese mismo esquema. No edites la referencia para apuntar a archivos distintos del escenario.

## Enfoque docente

- Problema: ¿quién cargó este archivo y cuándo?
- Solución: registrar y consultar actividades en Purview.
- Demo: preparar antes de clase; investigar un evento disponible; generar otro en vivo; verificarlo más tarde.
- Diferencia clave: la creación del archivo no garantiza disponibilidad inmediata de la evidencia.
- El script empaquetado requiere prueba en el ambiente de destino; la página describe el flujo previsto.

## Documentación oficial

- [Activar o desactivar auditoría](https://learn.microsoft.com/es-es/purview/audit-log-enable-disable)
- [Buscar en el registro de auditoría](https://learn.microsoft.com/en-us/purview/audit-search)
- [Search-UnifiedAuditLog](https://learn.microsoft.com/powershell/module/exchange/search-unifiedauditlog)
- [Actividades de auditoría](https://learn.microsoft.com/en-us/purview/audit-log-activities)
- [Microsoft Graph: cargar un archivo](https://learn.microsoft.com/en-us/graph/api/driveitem-put-content)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Acceder a los portales (Parcial)

- **Ruta:** [Microsoft Purview](https://purview.microsoft.com/) → Microsoft Purview → Soluciones → Auditoría.
- **En pantalla:** Inicia sesión con la identidad autorizada para la auditoría. El inventario de módulos y las conexiones PowerShell no tienen equivalente visual.
- **Evidencia:** Solución Audit accesible; identidad correcta.
- [Documentación oficial: Habilitar auditoría](https://learn.microsoft.com/en-us/purview/audit-log-enable-disable).

### Paso 2 — Inspeccionar auditoría (Lectura)

- **Ruta:** [Microsoft Purview](https://purview.microsoft.com/) → Soluciones → Audit.
- **En pantalla:** Busca el aviso de inicio de registro de actividad. Si aparece, la auditoría está pendiente de habilitación. Si no aparece, contrasta con la consulta PowerShell del paso.
- **Evidencia:** Estado observable; ausencia de aviso no sustituye la verificación del cmdlet.
- [Documentación oficial: Habilitar auditoría](https://learn.microsoft.com/en-us/purview/audit-log-enable-disable).

### Paso 3 — Habilitar auditoría (Acción alternativa)

- **Ruta:** [Microsoft Purview](https://purview.microsoft.com/) → Soluciones → Audit → Start recording user and admin activity.
- **En pantalla:** Solo si está desactivada y el instructor autoriza, selecciona el aviso para comenzar a registrar actividad. No desactives auditoría para repetir.
- **Evidencia:** Aviso desaparece tras propagación; los eventos pueden tardar horas.
- [Documentación oficial: Habilitar auditoría](https://learn.microsoft.com/en-us/purview/audit-log-enable-disable).

### Paso 4 — Generar actividad (Acción alternativa)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → Sitio raíz → Documentos → A365Lab/documents/finance → Cargar archivos.
- **En pantalla:** En un editor crea un TXT ficticio único AB650-Audit-...txt y cárgalo sin sobrescribir; apunta nombre, usuario y hora UTC.
- **Evidencia:** Archivo visible en la biblioteca; aún no demuestra ingesta de auditoría.
- [Documentación oficial: Buscar en auditoría](https://learn.microsoft.com/en-us/purview/audit-search).

### Paso 5 — Buscar evento de carga (Lectura)

- **Ruta:** [Microsoft Purview](https://purview.microsoft.com/) → Soluciones → Audit → Search / Buscar.
- **En pantalla:** Define rango UTC, actividad de carga de archivo (FileUploaded) y usuario/ruta según filtros disponibles. Inicia la búsqueda y espera su finalización.
- **Evidencia:** Resultado con fecha, usuario, sitio y nombre del TXT, o estado pendiente.
- [Documentación oficial: Buscar en auditoría](https://learn.microsoft.com/en-us/purview/audit-search).

### Paso 6 — Revisar evidencia (Lectura)

- **Ruta:** [Microsoft Purview](https://purview.microsoft.com/) → Audit → Búsquedas → Resultado → Detalles.
- **En pantalla:** Abre la búsqueda completada, revisa el registro y filtra por el nombre único. Si no existe todavía, amplía el intervalo y espera la ingesta.
- **Evidencia:** Evento FileUploaded correlacionado; no compartir datos reales.
- [Documentación oficial: Buscar en auditoría](https://learn.microsoft.com/en-us/purview/audit-search).
