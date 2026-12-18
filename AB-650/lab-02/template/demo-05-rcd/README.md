# AB-650 · Demo 02.5 — Restricted Content Discovery (RCD)

**Modalidad híbrida:** diagnóstico real de solo lectura + simulador didáctico. No se adquieren ni asignan licencias, se modifica RCD ni se consulta Copilot.

## Iniciar

Desde la carpeta de esta demo:

~~~powershell
Start-Process .\index.html
~~~

Introduce el dominio real en la página y pulsa Aplicar; los botones de copiar quedan bloqueados hasta hacerlo. Selecciona la carpeta actual de PowerShell (principal del curso o carpeta de la demo); las rutas se generan según tu elección. Selecciona la identidad, el permiso de Internal y el estado ficticio de RCD. Puedes incluir una segunda copia hipotética en otro sitio con acceso y sin restricción para discutir el alcance por sitio.

## 1. Diagnóstico de SharePoint (ventana A)

Reutiliza la sesión SPO de 02.4 o abre otra ventana PowerShell limpia con el módulo Microsoft.Online.SharePoint.PowerShell instalado. Si trabajas desde la carpeta principal del curso, la ruta del script es `.\lab-02\template\demo-05-rcd\scripts\Get-RcdReadiness.ps1`; si estás en la carpeta de la demo, es `.\scripts\Get-RcdReadiness.ps1`.

Comprueba la ubicación con `Get-Location` y ejecuta `Test-Path -LiteralPath '.\lab-02\template\demo-05-rcd\scripts\Get-RcdReadiness.ps1'` desde la carpeta principal. Si devuelve True, usa `& '.\lab-02\template\demo-05-rcd\scripts\Get-RcdReadiness.ps1' -Tenant $tenant -Mode SPO` (después de definir el tenant y conectar). Los ejemplos siguientes son desde la carpeta de la demo.

~~~powershell
$tenant = "tu-tenant.onmicrosoft.com"
$prefix = $tenant.Split(".")[0]
$spoAdminUrl = "https://$($prefix)-admin.sharepoint.com"

Connect-SPOService -Url $spoAdminUrl -UseSystemBrowser $true -ErrorAction Stop
.\scripts\Get-RcdReadiness.ps1 -Tenant $tenant -Mode SPO
~~~

El script consulta únicamente la propiedad del sitio AB650-Finance-Review y los dos grupos de prueba existentes de 02.4. Una propiedad disponible o un parámetro presente no acredita derechos de uso.

## 2. Inventario de licencias (ventana B)

Usa otra ventana PowerShell limpia con Microsoft.Graph.Authentication instalado, desde esta misma carpeta.

~~~powershell
$tenant = "tu-tenant.onmicrosoft.com"
Connect-MgGraph -TenantId $tenant -Scopes "Organization.Read.All" -ContextScope Process -ErrorAction Stop
.\scripts\Get-RcdReadiness.ps1 -Tenant $tenant -Mode Graph
~~~

Revisa los SKU y los requisitos de Microsoft Copilot y SharePoint Advanced Management (SAM). No actives pruebas ni suscripciones para ejecutar este material. E5 Developer y Copilot Studio Viral Trial no equivalen a una licencia de Microsoft 365 Copilot. Si en otro entorno se confirman las licencias, los roles y demás requisitos, Microsoft documenta la configuración mediante Set-SPOSite -RestrictContentOrgWideSearch; se incluye como referencia en la página, no como acción para este ensayo.

## 3. Experimentar en el simulador

En sus supuestos no existen otras asignaciones al sitio, los permisos y la configuración han propagado, la copia está indexada y cualquier experiencia de IA contaría con las licencias requeridas.

| Usuario | Read de Internal | RCD | Acceso directo a Finance Review | Elegibilidad para descubrimiento global de esa copia |
|---|---|---|---|---|
| Patti | No | Off | Sí | Elegible |
| Patti | No | On | Sí | No |
| Diego | No | Off | No | No |
| Diego | Sí | Off | Sí | Elegible |
| Diego | Sí | On | Sí | No |

El acceso al documento abierto y la búsqueda en contexto son distintos del descubrimiento global. Incluso con RCD, otra copia autorizada en un sitio sin esa restricción podría aparecer. Los resultados reales dependen de indexación, permisos, propagación y la experiencia de Copilot. RCD no cambia permisos ni retira el contenido del índice.

RAC (Restricted Access Control) limita acceso por pertenencia de grupo además de los permisos normales. Restricted SharePoint Search está en retiro; no usar para nuevas implementaciones.

## Validación y límites

- Registra el parámetro y la propiedad de RCD de tu propio laboratorio localmente. No publiques números de licencias, datos del tenant ni inventarios reales.
- Si el licenciamiento no está confirmado, utiliza exclusivamente las consultas de lectura y la simulación. Esta modalidad no cambia RCD ni valida una búsqueda real o resumen en Copilot.
- Comprueba los permisos efectivos en tu entorno de laboratorio. Los niveles de dos grupos no son una prueba completa de autorización.
- Se comprobaron las 24 combinaciones del modelo de la simulación y la sintaxis JavaScript, no un servicio real. El script de inventario consolidado requiere validación en el entorno del instructor.

## Referencias oficiales

- [Restricted Content Discovery](https://learn.microsoft.com/sharepoint/restricted-content-discovery)
- [Requisitos de SharePoint Advanced Management](https://learn.microsoft.com/sharepoint/sharepoint-advanced-management-prerequisites)
- [Restricted Access Control](https://learn.microsoft.com/sharepoint/restricted-access-control)
- [Restricted SharePoint Search](https://learn.microsoft.com/sharepoint/restricted-sharepoint-search)
- [Lab 2: Enable collaboration and govern its content](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/02-enable-collaboration-govern-content.html)
