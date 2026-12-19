# AB-650 · Demo 01.1 — Configuración organizacional

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-01\template\demo-01-configuracion`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-OrganizationBaseline.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Graph.Authentication','Microsoft.Graph.Identity.DirectoryManagement')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Conserva $org y $privacidad en la misma consola. Comprueba primero la cuenta conectada y el permiso de lectura de informes.


Plantilla maestra reutilizable.

## Objetivo

Identificar la configuración de la organización, distinguir dominios inicial y predeterminado y comprobar la privacidad de los informes respecto de una política ficticia. Practicar un escenario de incumplimiento y remediación sin modificar datos ni configuración en el tenant.

## Prerrequisitos

- Tenant de laboratorio autorizado, identidad con las funciones de lectura necesarias. Comprueba que tu suscripción permite el uso previsto.
- Windows PowerShell 5.1 y módulos Microsoft.Graph.Authentication y Microsoft.Graph.Identity.DirectoryManagement.
- Para Inspect: consentimiento delegado Organization.Read.All y ReportSettings.Read.All; el usuario debe estar autorizado para consultar estos datos. Simulate no necesita conexión ni consentimientos.
- Abre PowerShell dentro de la carpeta de esta demo. No publiques resultados, dominios, identificadores ni credenciales.

## Abrir la interfaz

```powershell
Start-Process .\index.html
```

Puedes abrirla también desde el index central del curso. Introduce el dominio de Microsoft 365 una sola vez; se aplicará a los comandos sin modificar el repositorio.

## Ejecutar el diagnóstico

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }

Get-Module -ListAvailable -Name Microsoft.Graph.Authentication,Microsoft.Graph.Identity.DirectoryManagement |
    Select-Object Name,Version

# Instalar solo si hace falta:
# Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
# Install-Module Microsoft.Graph.Identity.DirectoryManagement -Scope CurrentUser

.\scripts\Invoke-OrganizationBaseline.ps1 -TenantDomain $tenant -Stage Inspect
```

El resultado incluye nombre organizativo, país e idioma, lista de dominios verificados y la propiedad displayConcealedNames. La consulta comprueba que el tenant coincide con el dominio de trabajo. No exporta los resultados ni cambia ajustes.

## Simular y repetir

```powershell
.\scripts\Invoke-OrganizationBaseline.ps1 -TenantDomain $tenant -Stage Simulate
```

| Escenario | Valor | Evaluación respecto de la política ficticia |
|---|---|---|
| Incumplimiento simulado | False | NO CONFORME |
| Remediación simulada | True | CONFORME |

Los resultados son simulados; no se ha realizado un cambio de configuración. Para la clase siguiente, vuelve a ejecutar Inspect y Simulate. No es necesario restablecer el tenant.

## Interpretación y verificación visual

- displayConcealedNames=True oculta datos identificables en informes de uso; False permite que aparezcan. No es una medida universal de cumplimiento: depende de la política de la organización.
- País, idioma y nombre son inventario; no se evalúan como fallos de seguridad.
- En Microsoft 365 Admin Center: Settings > Org settings > Services > Reports. Revisa el ajuste de privacidad; no guardes cambios para repetir la demo.
- Si el cmdlet devuelve 403, verifica los permisos de lectura y la identidad conectada. No concedas permisos de escritura por una consulta.
- Si la autenticación se cancela, repite el inicio de sesión.
- Si if / elseif / else se ejecutan separados en PowerShell interactivo, copia todo el bloque como una instrucción o utiliza el script integrado.

## Alcance y metodología

Adaptación del primer ejercicio del Lab 1 para un tenant de práctica E5. El laboratorio oficial puede emplear E7 y contempla cambios globales de perfil, dirección y tema de la organización; aquí esos cambios no se realizan. El objetivo es demostrar inventario y privacidad con operaciones de lectura y casos ficticios. El script empaquetado debe verificarse en el entorno de destino.

## Documentación oficial

- [Lab 1: Operate the Microsoft 365 tenant](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/01-operate-microsoft-365-tenant.html)
- [Microsoft Graph: obtener la configuración de informes](https://learn.microsoft.com/en-us/graph/api/adminreportsettings-get)
- [Microsoft Graph: propiedad displayConcealedNames](https://learn.microsoft.com/en-us/graph/api/resources/adminreportsettings)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Validar sesión del portal (Parcial)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Microsoft 365 admin center → Cuenta y organización.
- **En pantalla:** Inicia sesión con la cuenta autorizada de lectura. Revisa que el tenant sea el solicitado; los scopes de Graph se inspeccionan por comandos.
- **Evidencia:** Identidad y directorio correctos.
- [Documentación oficial: Privacidad de informes](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports).

### Paso 2 — Consultar perfil (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración → Configuración de la organización → Perfil de organización.
- **En pantalla:** Abre Información de la organización; observa datos generales y compara con Entra ID > Información general. Algunos atributos Graph no se muestran juntos.
- **Evidencia:** Nombre y datos disponibles coinciden; no guardar cambios.
- [Documentación oficial: Privacidad de informes](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports).

### Paso 3 — Revisar dominios (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración → Dominios → Dominio.
- **En pantalla:** Identifica dominio predeterminado e inicial onmicrosoft.com a partir del inventario visible; confirma en Entra o Graph si no aparece el indicador inicial.
- **Evidencia:** Lista y dominio por defecto, no confundir inicial con predeterminado.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).

### Paso 4 — Inspeccionar privacidad (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración → Configuración de la organización → Servicios → Informes / Reports.
- **En pantalla:** Lee la opción de ocultar nombres de usuarios, grupos y sitios. No alternes ni guardes la opción en el tenant real.
- **Evidencia:** Estado de la casilla se corresponde con displayConcealedNames.
- [Documentación oficial: Privacidad de informes](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports).

### Paso 5 — Comparar con la política ficticia (Simulación)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración de la organización → Servicios → Informes.
- **En pantalla:** Presenta el estado observado y la política ficticia del ejercicio; analiza qué ocurriría si cambiara la casilla, sin guardarla. Usa el resultado simulado del script para comparar.
- **Evidencia:** Conclusión conforme/no conforme, sin modificar privacidad.
- [Documentación oficial: Privacidad de informes](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports).

### Paso 6 — Repetir diagnóstico (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Informes → Uso → Configuración de la organización.
- **En pantalla:** Vuelve a observar el ajuste y el informe de uso si el rol lo permite; conserva la comparación ficticia en clase.
- **Evidencia:** El estado real no cambia durante el ensayo.
- [Documentación oficial: Privacidad de informes](https://learn.microsoft.com/en-us/microsoft-365/admin/activity-reports/activity-reports).
