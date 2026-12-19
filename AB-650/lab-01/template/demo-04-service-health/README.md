# AB-650 · Demo 01.4 — Service Health y conectividad

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-01\template\demo-04-service-health`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-ServiceHealthDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Graph.Authentication')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Health e Incidents requieren Graph y ServiceHealth.Read.All; Connectivity requiere Test-NetConnection; Simulate no requiere Graph.


Plantilla maestra reutilizable.

## Objetivo

Investigar un reporte de lentitud o indisponibilidad de Microsoft 365, separando tres evidencias: estado de servicio, accesibilidad TCP y calidad de conexión. Aprender a correlacionarlas sin confundir una señal de diagnóstico con una causa raíz confirmada.

## Requisitos

- Windows PowerShell 5.1 y un tenant autorizado. Microsoft.Graph.Authentication para Health e Incidents y permiso delegado ServiceHealth.Read.All. La identidad debe estar autorizada para consultar Service Health.
- Connectivity utiliza Test-NetConnection de Windows; Simulate no requiere Graph, red ni autenticación.
- No es necesario cambiar firewall, proxy, licencias, usuarios o avisos. No se comparte el identificador del informe personal, dirección IP, ubicación, títulos de incidentes ni datos reales del tenant.

### Preparar un equipo nuevo

```powershell
Get-Module -ListAvailable Microsoft.Graph.Authentication |
    Select-Object Name,Version

# Solo si no aparece el modulo:
# [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
# Install-Module Microsoft.Graph.Authentication -Scope CurrentUser -Repository PSGallery

Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
```

Si Connect-MgGraph no se reconoce en un nuevo perfil, comprueba la instalación e importación. Si PSGallery pide NuGet o confirmación, revisa el origen antes de autorizar. No instales todos los módulos de Graph innecesariamente.

## Abrir la página

Desde la carpeta de la demo:

```powershell
Start-Process .\index.html
```

El index central transmite el dominio a la guía y a los comandos de copia. El HTML no ejecuta cambios ni solicita credenciales.

## Consultar salud e incidentes

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }

.\scripts\Invoke-ServiceHealthDemo.ps1 -TenantDomain $tenant -Stage Health
.\scripts\Invoke-ServiceHealthDemo.ps1 -TenantDomain $tenant -Stage Incidents
```

Health consulta todas las páginas de healthOverviews y presenta servicios, estados, agrupación y servicios que requieren revisión. Convierte las tablas hash de las respuestas Graph en objetos con propiedades para evitar Group-Object con nombres vacíos.

Incidents consulta problemas no resueltos y muestra un resumen por servicio y clasificación (incident/advisory); no presenta identificadores, títulos ni detalles privados. Un servicio puede tener más de un problema y varios servicios pueden verse afectados. Los estados no operativos necesitan interpretación; no todos significan interrupción. Si no se obtienen datos o falla la API, no infieras que todo funciona.

En [Microsoft 365 Admin Center](https://admin.cloud.microsoft/), entra a Health > Service health y compara estados e impacto. Puedes revisar los controles de notificaciones sin guardar cambios; no se modificaron notificaciones de correo en esta adaptación.

## Prueba TCP (443)

```powershell
.\scripts\Invoke-ServiceHealthDemo.ps1 -TenantDomain $tenant -Stage Connectivity
```

Consulta cuatro destinos de ejemplo: login.microsoftonline.com, graph.microsoft.com, outlook.office365.com y teams.microsoft.com. True indica conexión TCP al puerto 443, no disponibilidad de aplicaciones ni calidad para voz/vídeo. False exige investigar la ruta, DNS, firewall y proxy (una conexión directa puede fallar en una red que usa proxy). No determinado significa que la prueba no se pudo completar. No es una comprobación exhaustiva de endpoints Microsoft 365.

## Verificación visual de calidad

Abre [Microsoft 365 Network Connectivity Test](https://connectivity.m365.cloud.microsoft). Revisa el mapa, el benchmark de calidad relativo a clientes de la zona y Details. Distingue los rangos de puntuación de los porcentajes de clientes en cada rango. Revisa el punto de salida, puntos de entrada a la red Microsoft, calidad y recomendaciones disponibles. El mapa no es una traza física de paquetes. Algunas métricas requieren pruebas avanzadas. Si existe un segundo cliente autorizado, compara ambos. No publiques enlaces de informes, identificadores, ubicaciones, IP ni detalles de red privada.

## Repetir la simulación

```powershell
.\scripts\Invoke-ServiceHealthDemo.ps1 -TenantDomain $tenant -Stage Simulate
```

| Service Health ficticio | TCP 443 ficticio | Siguiente investigación |
|---|---|---|
| Operativo | True | Aplicación, autenticación, síntomas y configuración |
| Operativo | False | Conectividad, proxy, DNS y ruta |
| Degradado | True | Correlacionar problema reportado con alcance real |
| Degradado | False | Investigar ambas condiciones |

Los escenarios son datos locales, no incidentes creados ni bloqueos de red. Repite Health/Incidents para obtener resultados de la fecha y Simulate para mantener los cuatro escenarios disponibles aun cuando todos los servicios funcionen. No hay remediación global ni cambios que deshacer.

## Alcance y validación

Adaptación del Lab 1 para enseñar diagnóstico de Microsoft 365. No se automatizó ni modificó la configuración de notificaciones globales. La comparación desde un segundo cliente es una extensión opcional si está disponible. El script integrado debe probarse en el equipo de destino. Los gráficos de ejemplo contienen únicamente números ficticios.

## Referencias oficiales

- [Microsoft Graph: healthOverviews](https://learn.microsoft.com/en-us/graph/api/serviceannouncement-list-healthoverviews)
- [Microsoft Graph: list issues](https://learn.microsoft.com/en-us/graph/api/serviceannouncement-list-issues)
- [Microsoft 365 Network Connectivity Test](https://learn.microsoft.com/en-us/microsoft-365/enterprise/office-365-network-mac-perf-onboarding-tool)
- [Evaluar conectividad de Microsoft 365](https://learn.microsoft.com/en-us/microsoft-365/enterprise/assessing-network-connectivity)
- [Microsoft 365 URLs e intervalos de IP](https://learn.microsoft.com/en-us/microsoft-365/enterprise/urls-and-ip-address-ranges)
- [Instalación de Graph PowerShell](https://learn.microsoft.com/powershell/microsoftgraph/installation)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Preparar administrador (Parcial)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Microsoft 365 admin center → Cuenta activa → Estado.
- **En pantalla:** Abre el centro con una identidad con derecho a leer Service Health. Para comprobar módulos y permisos Graph utiliza el comando original.
- **Evidencia:** Acceso a Health confirmado, sin modificaciones.
- [Documentación oficial: Estado de servicio](https://learn.microsoft.com/en-us/microsoft-365/enterprise/view-service-health).

### Paso 2 — Ver salud (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Estado / Health → Service health → Todos los servicios.
- **En pantalla:** Observa estados operativos, degradados e interrupciones. No infieras impacto local a partir de una sola etiqueta.
- **Evidencia:** Estado de servicios del tenant en ese momento.
- [Documentación oficial: Estado de servicio](https://learn.microsoft.com/en-us/microsoft-365/enterprise/view-service-health).

### Paso 3 — Investigar incidencias (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Estado / Health → Service health → Problemas activos.
- **En pantalla:** Abre un advisory o incidente de interés; revisa servicio, impacto, estado y actualizaciones sin revelar datos del tenant.
- **Evidencia:** Incidencia correlacionable con el síntoma.
- [Documentación oficial: Estado de servicio](https://learn.microsoft.com/en-us/microsoft-365/enterprise/view-service-health).

### Paso 4 — Comprobar conectividad (Parcial)

- **Ruta:** [Microsoft 365 Network Connectivity](https://connectivity.m365.cloud.microsoft/) → Network connectivity test → Ejecutar prueba → Resultados.
- **En pantalla:** Prueba desde la máquina del alumno; la herramienta incluye señales de conectividad/calidad, pero no reproduce exactamente los cuatro Test-NetConnection TCP:443.
- **Evidencia:** Evidencia complementaria de red; TCP exacto requiere PowerShell.
- [Documentación oficial: Prueba de conectividad](https://learn.microsoft.com/en-us/microsoft-365/networking/office-365-network-mac-perf-onboarding-tool).

### Paso 5 — Mostrar calidad (Lectura)

- **Ruta:** [Microsoft 365 Network Connectivity](https://connectivity.m365.cloud.microsoft/) → Network connectivity test → Run test → Network assessment / mapa.
- **En pantalla:** Ejecuta la prueba y revisa calificación, ubicación aproximada, rutas de red e insights que estén disponibles.
- **Evidencia:** Captura de evaluación de red sin datos personales.
- [Documentación oficial: Prueba de conectividad](https://learn.microsoft.com/en-us/microsoft-365/networking/office-365-network-mac-perf-onboarding-tool).

### Paso 6 — Correlacionar escenarios (Simulación)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Service health → Estado del servicio → Connectivity.
- **En pantalla:** Contrasta estado oficial y la prueba de red con la matriz ficticia de cuatro casos del demo. No existe una pantalla que emita esas mismas conclusiones automáticamente.
- **Evidencia:** Decisión razonada; no atribuir causalidad solo a TCP.
- [Documentación oficial: Estado de servicio](https://learn.microsoft.com/en-us/microsoft-365/enterprise/view-service-health).

### Paso 7 — Validar la decisión (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Health → Service health → Incidencia seleccionada.
- **En pantalla:** Reconsulta el estado, compara con Connectivity y síntomas del usuario. Anota la causa aún no confirmada.
- **Evidencia:** Hipótesis y siguiente paso justificadas.
- [Documentación oficial: Estado de servicio](https://learn.microsoft.com/en-us/microsoft-365/enterprise/view-service-health).
