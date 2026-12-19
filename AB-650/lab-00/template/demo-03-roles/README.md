# AB-650 · Demo 00.3 — Roles administrativos reproducibles

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-00\template\demo-03-roles`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\01-Prepare.ps1','scripts\02-Detect.ps1','scripts\03-Remediate.ps1','scripts\04-Validate.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Graph.Authentication','Microsoft.Graph.Users','Microsoft.Graph.Identity.DirectoryManagement','Microsoft.Graph.Identity.Governance')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Usa una identidad y una unidad administrativa ficticias, exclusivas del ejercicio; conserva las variables $alias y $au en la misma sesión.


Plantilla maestra reutilizable.

## Escenario
Demostración de mínimo privilegio basada en una identidad ficticia dedicada, deshabilitada, y una unidad administrativa vacía. El único rol del escenario es Helpdesk Administrator, delimitado a esa unidad. No se concede Global Administrator, no se habilita acceso y no se eliminan usuarios, unidades ni roles ajenos. Las cifras y nombres de ejemplo no representan datos de un tenant real.

## Preparación inicial (una sola vez)
En un entorno autorizado y aislado para pruebas, crea una identidad de ejemplo como usuario con inicio de sesión bloqueado y una unidad administrativa dedicada **sin miembros**. Asigna únicamente la licencia que corresponda a Entra ID P1/P2 y valida su provisionamiento. Al crear el usuario, usa una contraseña temporal única, no la almacenes en GitHub y mantén la cuenta deshabilitada. Puedes configurar estos recursos desde [Microsoft Entra](https://entra.microsoft.com). Los nombres de ejemplo no tienen que coincidir con tus nombres reales; pásalos como parámetros.

Requisitos: módulos Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement y Microsoft.Graph.Identity.Governance. Cuenta con roles de administración autorizados para la operación. Licencia Entra ID P1/P2 apropiada para la delegación. E5 Developer no es una licencia de capacitación general.

## Ejecutar el demo
Abre `index.html` desde el panel central. Desde la carpeta del demo:

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
$alias = "role-demo-example"
$au = "Role-Demo-Unit-Example"
# Plan sin cambios
.\scripts\01-Prepare.ps1 -TenantDomain $tenant -DemoAlias $alias -UnitName $au
# Preparar solo tras aprobar el plan
.\scripts\01-Prepare.ps1 -TenantDomain $tenant -DemoAlias $alias -UnitName $au -Apply
.\scripts\02-Detect.ps1 -TenantDomain $tenant -DemoAlias $alias -UnitName $au
# Plan de remediacion
.\scripts\03-Remediate.ps1 -TenantDomain $tenant -DemoAlias $alias -UnitName $au
# Tras revisar el plan, aplicar solo al rol del demo
.\scripts\03-Remediate.ps1 -TenantDomain $tenant -DemoAlias $alias -UnitName $au -Apply
.\scripts\04-Validate.ps1 -TenantDomain $tenant -DemoAlias $alias -UnitName $au
```
Repite desde Prepare. Los scripts de escritura requieren -Apply y confirmación, verifican identidad deshabilitada y alcance exacto. Prepare exige una unidad vacía y licencia Entra apropiada con plan provisionado; Remediate elimina solo la asignación exacta aunque existan otras asignaciones. La validación se limita a roles directos; no demuestra ausencia de permisos heredados ni elegibilidad PIM. No habilites la cuenta ni incorpores recursos reales a la unidad.

Los comandos manuales de esta metodología se pueden practicar en el portal; los scripts empaquetados deben probarse antes de impartir una clase.

## Referencias
- [Asignar roles de Entra](https://learn.microsoft.com/entra/identity/role-based-access-control/manage-roles-portal)
- [Unidades administrativas](https://learn.microsoft.com/entra/identity/role-based-access-control/administrative-units)
- [Mínimo privilegio](https://learn.microsoft.com/entra/identity/role-based-access-control/best-practices)
- [Eliminar asignación de rol](https://learn.microsoft.com/graph/api/unifiedroleassignment-delete)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Preparar identidad y ámbito (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios; Roles y administradores → Unidades administrativas.
- **En pantalla:** Crea la identidad ficticia deshabilitada y una unidad vacía dedicada, si no existen; comprueba P1/P2 y registra los nombres exactos del paso.
- **Evidencia:** Cuenta dedicada bloqueada y unidad de administración vacía.
- [Documentación oficial: Unidades administrativas](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/admin-units-manage).

### Paso 2 — Asignar privilegio en el ámbito (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Roles y administradores → Unidades administrativas → Unidad de prueba → Roles y administradores.
- **En pantalla:** Selecciona Helpdesk Administrator y agrega exclusivamente la identidad ficticia. No asignar en la página general de roles del tenant.
- **Evidencia:** Rol presente solo en la unidad; cuenta sigue bloqueada.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).

### Paso 3 — Detectar asignación (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Unidades administrativas → Unidad de prueba → Roles y administradores → Helpdesk Administrator.
- **En pantalla:** Inspecciona la asignación y el usuario. Contrasta con Roles asignados de la identidad; no confundas alcance de unidad con directorio completo.
- **Evidencia:** Se identifica la asignación directa exacta y su ámbito.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).

### Paso 4 — Retirar asignación (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Unidades administrativas → Unidad de prueba → Roles y administradores → Helpdesk Administrator → Asignaciones.
- **En pantalla:** Selecciona la asignación del usuario de prueba y usa Quitar. Confirma que la unidad exacta y el usuario coinciden; no toques roles ajenos.
- **Evidencia:** Desaparece solo la asignación del escenario.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).

### Paso 5 — Validar mínimo privilegio (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Unidades administrativas → Unidad de prueba → Roles y administradores.
- **En pantalla:** Actualiza y verifica el rol; vuelve a Usuarios y verifica la identidad bloqueada. La UI no sustituye una auditoría exhaustiva de roles transitivos.
- **Evidencia:** Rol de prueba ausente; cuenta y unidad conservadas.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).

### Paso 6 — Repetir ciclo (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Unidades administrativas → Unidad de prueba → Helpdesk Administrator.
- **En pantalla:** Solo al comenzar otra clase y tras confirmar que el ámbito es el mismo, vuelve a agregar la asignación de prueba. No concedas roles globales.
- **Evidencia:** Línea base reproducible sin recrear objetos.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).
