# AB-650 · Demo 02.5 — Restricted Content Discovery (RCD)

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-02\template\demo-05-rcd`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Get-RcdReadiness.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Online.SharePoint.PowerShell','Microsoft.Graph.Authentication')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Dos ventanas independientes: A SPO y B Graph. El sitio y grupos de Demo 02.4 deben existir. Si no se confirma licenciamiento Copilot/SAM, solo lectura y simulación.


**Modalidad híbrida:** diagnóstico real de solo lectura + simulador didáctico. No se adquieren ni asignan licencias, se modifica RCD ni se consulta Copilot.

## Iniciar

Desde la carpeta de esta demo:

~~~powershell
Start-Process .\index.html
~~~

Introduce el dominio real en la página y pulsa Aplicar; los botones de copiar quedan bloqueados hasta hacerlo. Cada botón copia la preparación de la carpeta del demo. Selecciona la identidad, el permiso de Internal y el estado ficticio de RCD. Puedes incluir una segunda copia hipotética en otro sitio con acceso y sin restricción para discutir el alcance por sitio.

## 1. Diagnóstico de SharePoint (ventana A)

Reutiliza la sesión SPO de 02.4 o abre otra ventana limpia con el módulo Microsoft.Online.SharePoint.PowerShell. En ambas ventanas realiza Paso 0 antes de conectar. Los ejemplos siguientes se ejecutan desde la carpeta del demo.

~~~powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
$prefix = $tenant.Split(".")[0]
$spoAdminUrl = "https://$($prefix)-admin.sharepoint.com"

Connect-SPOService -Url $spoAdminUrl -UseSystemBrowser $true -ErrorAction Stop
.\scripts\Get-RcdReadiness.ps1 -Tenant $tenant -Mode SPO
~~~

El script consulta únicamente la propiedad del sitio AB650-Finance-Review y los dos grupos de prueba existentes de 02.4. Una propiedad disponible o un parámetro presente no acredita derechos de uso.

## 2. Inventario de licencias (ventana B)

Usa otra ventana PowerShell limpia con Microsoft.Graph.Authentication instalado, desde esta misma carpeta.

~~~powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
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


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Consultar RCD (Lectura)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → Active sites → AB650-Finance-Review → Settings → Restrict content from Microsoft Copilot.
- **En pantalla:** Observa el estado sin cambiarlo. Consulta también permisos del sitio y grupos Finance/Internal desde permisos avanzados. Si el ajuste no aparece verifica requisitos/licencia; no habilites pruebas.
- **Evidencia:** Estado visual del control (si disponible) y permisos; no acredita licencia.
- [Documentación oficial: Restricted Content Discovery](https://learn.microsoft.com/en-us/sharepoint/restricted-content-discovery).

### Paso 2 — Revisar suscripciones (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias / Sus productos.
- **En pantalla:** Busca Microsoft 365 Copilot y confirma requisitos de SharePoint Advanced Management con el instructor. El listado de SKU no certifica por sí solo el entitlement.
- **Evidencia:** Inventario de licencias y decisión de usar solo simulación si falta habilitación.
- [Documentación oficial: Restricted Content Discovery](https://learn.microsoft.com/en-us/sharepoint/restricted-content-discovery).

### Paso 3 — Comparar acceso directo (Lectura)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → AB650-Finance-Review → Permisos del sitio → Check Permissions → Documento.
- **En pantalla:** Valida Diego/Patti y su acceso por los grupos de la demo 02.4. No alternes RCD en este tenant: compara escenarios con el simulador.
- **Evidencia:** Acceso directo y descubrimiento son controles distintos.
- [Documentación oficial: Permisos de sitio](https://learn.microsoft.com/en-us/sharepoint/customize-sharepoint-site-permissions).

### Paso 4 — Comparar controles (Simulación)

- **Ruta:** Explorador / simulador local → Página del demo → Simulador → Seleccionar usuario, Read y RCD.
- **En pantalla:** Cambia los controles en la simulación, incluida una copia hipotética en otro sitio. Explica cuándo corresponde RCD frente a RAC. No ejecutar Set-SPOSite de referencia.
- **Evidencia:** Predicción didáctica, sin cambio real ni consulta funcional a Copilot.
- [Documentación oficial: Restricted Content Discovery](https://learn.microsoft.com/en-us/sharepoint/restricted-content-discovery).
