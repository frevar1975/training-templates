# AB-650 · Demo 01.3 — Licencias por grupos

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-01\template\demo-03-licencias-grupos`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-GroupLicensingDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Graph.Authentication','Microsoft.Graph.Users','Microsoft.Graph.Groups','Microsoft.Graph.Identity.DirectoryManagement')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Revisa capacidad del SKU, cuentas dedicadas y miembros directos antes de modificar grupos de licencias; espera propagación y valida cada etapa.


Plantilla maestra reutilizable.

## Objetivo

Demostrar, con identidades y grupos dedicados, que la asignación de licencias por grupo no se hereda a través de grupos anidados. Diagnosticar el resultado, resolverlo asignando E5 al grupo directo y retirar únicamente las asignaciones de prueba para repetir la clase.

## Requisitos y protección

- Tenant de pruebas autorizado, Windows PowerShell 5.1, Microsoft Graph PowerShell: Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Groups y Microsoft.Graph.Identity.DirectoryManagement. Verifica los términos y la elegibilidad de la suscripción E5 Developer; no presupongas que cubre licencias generales de aula.
- SKU DEVELOPERPACK_E5 con dos unidades libres al comenzar. El consumo agregado puede cambiar por otras actividades autorizadas del tenant. No se retiran licencias a otros usuarios para conseguir capacidad.
- Identidad administrativa autorizada para cada etapa: lectura de organización, usuarios y grupos; en Setup, creación de usuarios y grupos mediante User.ReadWrite.All y Group.ReadWrite.All; para Prepare/Remediate/Reset, LicenseAssignment.ReadWrite.All. El permiso delegado no sustituye los roles de autorización de Entra/Microsoft 365.
- Se emplean grupos de seguridad estáticos, no habilitados para correo y no asignables a roles. Las cuentas son ficticias y están bloqueadas para inicio de sesión. No se conceden roles administrativos.
- Ubicación de uso de ejemplo US, coherente con un escenario ficticio; si se utiliza otra ubicación autorizada, conserva el mismo valor de -UsageLocation en todas las etapas. Nunca alteres ubicación de usuarios ajenos para sortear restricciones.
- Ante colisiones, membresías inesperadas, cuentas activas, licencias ajenas o estados ambiguos, detén el ejercicio y revisa manualmente. No adaptes los controles para autorizar grupos de producción.

## Recursos ficticios dedicados

| Recurso | Identificador de ejemplo |
|---|---|
| Usuario bloqueado directo | ab650-lic-direct |
| Usuario bloqueado anidado | ab650-lic-nested |
| Grupo de seguridad Parent | AB650-Lic-Demo-Parent |
| Grupo de seguridad Child | AB650-Lic-Demo-Child |

Parent contiene Direct y Child; Child contiene Nested. El marcador de descripción de los grupos es AB650 Lab 1 - Licenciamiento reproducible. No se cambian usuarios existentes que no coincidan con el escenario. Los nombres son ficticios y no incluyen ningún dominio real. El script consulta siempre los IDs en el tenant configurado.

## Abrir la página y ejecutar

Desde la carpeta de esta demo:

```powershell
Start-Process .\index.html
```

El index central transmite el dominio al abrir la guía. Cada comando se ejecuta únicamente por acción del instructor en PowerShell.

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }

Get-Module -ListAvailable -Name Microsoft.Graph.Authentication,Microsoft.Graph.Users,Microsoft.Graph.Groups,Microsoft.Graph.Identity.DirectoryManagement |
    Select-Object Name,Version

.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Inspect
```

Si falta algún módulo, instala únicamente ese módulo con Install-Module -Scope CurrentUser. La etapa Inspect muestra la capacidad real y existencia de las identidades/grupos sin modificarlos.

### Preparación inicial (una vez)

```powershell
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Setup -Confirm
```

Confirma el cambio solo si son los recursos de prueba previstos. Setup comprueba los recursos existentes antes de completar los faltantes; crea contraseñas aleatorias para cuentas bloqueadas y no las registra. Valida las membresías y no asigna ninguna licencia. Si se interrumpe o un recurso todavía no se propaga, repite Inspect antes de continuar. Si ya tienes la estructura preparada sin licencias, no es necesario recrearla.

### Ciclo por clase

```powershell
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Prepare -Confirm
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Detect
```

Prepare asigna E5 solo a Parent. Detect confirma el problema únicamente cuando Direct tiene E5 Active desde Parent y Nested no tiene E5 ni asignaciones. Si dice PENDIENTE/REVISAR, revisa el estado y errores, espera y vuelve a ejecutar Detect. No repitas Prepare para acelerar el procesamiento.

```powershell
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Remediate -Confirm
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Validate
```

Remediate solicita E5 para Child solo tras confirmar el diagnóstico. Validate comprueba ambos usuarios, sus orígenes respectivos y estado activo sin errores. La estructura de grupos no cambia. Si aparece un estado pendiente, vuelve a consultar Validate.

```powershell
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage Reset -Confirm
.\scripts\Invoke-GroupLicensingDemo.ps1 -TenantDomain $tenant -Stage ResetCheck
```

Reset confirma y retira E5 exclusivamente de los dos grupos identificados; no elimina identidades ni membresías. ResetCheck requiere ausencia de licencias y estados pendientes de los recursos de prueba; verifica capacidad sin exigir un número global fijo. Si la retirada aún se procesa, vuelve a consultar. Si quedan estados inesperados, investiga manualmente. No cambies asignaciones de otros usuarios. El siguiente curso comienza en Prepare solamente cuando ResetCheck sea satisfactorio.

## Resultados esperados (escenarios didácticos)

| Etapa | Parent | Child | Direct | Nested |
|---|---|---|---|---|
| Setup / Reset confirmado | Sin E5 | Sin E5 | Sin E5 | Sin E5 |
| Detect confirmado | E5 | Sin E5 | E5 desde Parent | Sin E5 |
| Validate confirmado | E5 | E5 | E5 desde Parent | E5 desde Child |

No se trata de licencias directas. El campo assignedByGroup permite comprobar el origen. Que el grupo muestre E5 asignada no garantiza la disponibilidad inmediata para sus miembros: la solicitud se procesa de forma asíncrona. Los estados QueuedForProcessing, ProcessingInProgress y ProcessingComplete describen el procesamiento; el estado individual Active y el error None o vacío confirman la asignación esperada.

## Verificación visual y solución de problemas

- En Microsoft 365 Admin Center, Billing > Licenses, revisa las asignaciones al grupo. En Users > Active users, revisa solo las dos identidades ficticias.
- Si una consulta no devuelve Id, inclúyelo explícitamente en -Property y verifica que coincida con el identificador utilizado en la solicitud; nunca emplees un ID vacío.
- Si la asignación o retirada está pendiente, espera y consulta la etapa de validación. No asignes directamente al usuario ni elimines la cuenta para liberar una licencia heredada.
- Si se presenta un error, documenta LicenseAssignmentStates: estado, error y origen. Si hay otros miembros o discrepancias, detén el script; no se deben ajustar las membresías de grupos ajenos.
- El script integrado requiere validación en el entorno de destino. Los diagramas ilustran los escenarios previstos y no contienen datos de ningún tenant real.

## Documentación oficial

- [Asignación de licencias basada en grupos y limitaciones](https://learn.microsoft.com/en-us/entra/fundamentals/concept-group-based-licensing)
- [Asignar licencias a un grupo con Microsoft Graph](https://learn.microsoft.com/graph/api/group-assignlicense)
- [licenseAssignmentState: origen y errores](https://learn.microsoft.com/graph/api/resources/licenseassignmentstate)
- [Microsoft Graph PowerShell: Set-MgGroupLicense](https://learn.microsoft.com/powershell/module/microsoft.graph.groups/set-mggrouplicense)
- [Lab 1 oficial de AB-650](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/01-operate-microsoft-365-tenant.html)

Adaptación del laboratorio oficial a un entorno de prueba E5 Developer; no se comprueban ni afirman entitlements de Copilot, Agent 365 o E7 inexistentes.


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Comprobar capacidad (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → E5.
- **En pantalla:** Comprueba que haya capacidad para los dos usuarios de prueba y revisa asignaciones existentes. No retires puestos de terceros.
- **Evidencia:** Capacidad y SKU confirmado antes de la prueba.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).

### Paso 2 — Preparar jerarquía (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Grupos → Todos los grupos.
- **En pantalla:** Crea solo si faltan las dos cuentas ficticias bloqueadas y los grupos AB650-Lic-Demo-Parent y AB650-Lic-Demo-Child (seguridad, asignados). Parent contiene Direct y Child; Child contiene Nested. Usa exactamente los nombres y descripción del escenario.
- **Evidencia:** Relación Parent → Direct + Child; Child → Nested.
- [Documentación oficial: Administrar grupos](https://learn.microsoft.com/en-us/entra/fundamentals/how-to-manage-groups).

### Paso 3 — Licenciar Parent (Acción alternativa)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → Asignar licencias → AB650-Lic-Demo-Parent.
- **En pantalla:** Selecciona solo Parent para asignar el SKU de práctica. Espera el procesamiento sin repetir la solicitud.
- **Evidencia:** Grupo Parent licenciado, Direct recibe licencia tras propagación.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).

### Paso 4 — Comprobar anidación (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → Producto → Grupos / Usuarios.
- **En pantalla:** Inspecciona asignaciones y errores; Direct debe recibir E5 y Nested no. Revisa membresía en Entra sin cambiarla; espera si hay procesamiento.
- **Evidencia:** Se demuestra que el grupo anidado no transmite licencia.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).

### Paso 5 — Licenciar Child (Acción alternativa)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → Asignar licencias → AB650-Lic-Demo-Child.
- **En pantalla:** Asigna E5 directamente a Child solo después de confirmar el diagnóstico y capacidad. No modifiques la estructura de grupos.
- **Evidencia:** Child licenciado; Nested empieza a recibir la asignación.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).

### Paso 6 — Validar origen (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → Producto E5 → Asignaciones y errores.
- **En pantalla:** Revisa Direct/Nested y los grupos de origen respectivos; abre Usuarios activos > Licencias y aplicaciones si hace falta.
- **Evidencia:** Ambos licenciados sin error; corroborar origen exacto con script si no se muestra.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).

### Paso 7 — Restablecer asignaciones (Acción alternativa)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → Producto → Asignaciones de grupos.
- **En pantalla:** Desasigna exclusivamente el SKU de los dos grupos de prueba. No elimines grupos, usuarios o licencias ajenas; espera propagación.
- **Evidencia:** Las asignaciones de grupo de la demo se retiran.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).

### Paso 8 — Verificar reinicio (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Licencias → Producto → Grupos.
- **En pantalla:** Actualiza y verifica que Parent/Child no tengan la asignación y que las dos cuentas no conserven E5 por otro origen.
- **Evidencia:** Escenario limpio; si hay otras licencias no las retires automáticamente.
- [Documentación oficial: Licencias de grupos](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign).
