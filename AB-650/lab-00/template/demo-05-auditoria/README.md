# AB-650 · Demo 00.5 — Auditoría con Microsoft Purview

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
$tenant = "TU-TENANT.onmicrosoft.com"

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
