# AB-650 · Demo 01.4 — Service Health y conectividad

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
$tenant = "TU-TENANT.onmicrosoft.com"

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
