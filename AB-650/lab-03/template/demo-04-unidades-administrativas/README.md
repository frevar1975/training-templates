# Demo 03.4 — Unidades administrativas y Helpdesk

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-03\template\demo-04-unidades-administrativas`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-AdministrativeUnitDemo.ps1')) {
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

**Prerrequisito específico:** Completa Demo 03.1; comprueba rol, pertenencia a AU y cuentas de control. No delegues a una identidad con otros privilegios sin evaluar.


**Problema → solución → demo.** Un técnico de soporte debe restablecer contraseñas solo en su región.

## Abrir la guía

Desde la carpeta de este demo (realiza Paso 0): `Start-Process .\index.html`.

Desde la carpeta del demo: `Start-Process .\index.html`. Introduce el dominio en el índice o en esta guía y ejecuta Paso 0. El alias de Allan es configurable (por defecto `adeyoung`; algunos tenants usan `AllanD`).

## Prerrequisitos

- Tenant de práctica autorizado; no producción. Windows PowerShell 5.1 y Microsoft.Graph.Authentication. Si hay conflictos, abre `powershell.exe -NoProfile`.
- Cinco cuentas ficticias de Demo 03.1, sin roles administrativos para Dana y Sam. Allan Deyoung debe estar autorizado y habilitado, con Entra ID P1/P2. El administrador que ejecuta la preparación debe disponer de permisos de administración de roles; no usar Allan para la preparación.
- El script comprueba nombres, unidad marcada, pertenencia, plan de licencia y roles. Las consultas transitivas usan Graph beta (eventualmente consistente). Si hay asignaciones ajenas, detén el escenario y revisa; nunca las retires para forzar el ejercicio.
- Los modos de cambio exigen `-Apply` y palabra de confirmación. Se conecta explícitamente al tenant en cada ejecución. Inspecciona el script antes de ejecutar. No hay contraseñas ni IDs preconfigurados.

## Comandos desde la carpeta del demo

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
$alias = Read-Host 'Alias de Allan (ej. adeyoung)'
$script = '.\scripts\Invoke-AdministrativeUnitDemo.ps1'

& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Inspect
& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Setup -Apply
& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Delegate -Apply
& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Enable -Apply
```

En la carpeta del demo, usa `$script = '.\scripts\Invoke-AdministrativeUnitDemo.ps1'`.

## Prueba visual (manual)

Abre Edge InPrivate, inicia sesión en [Entra](https://entra.microsoft.com) como Allan, no como administrador del instructor. Ve a Usuarios. Intenta restablecer la contraseña de AB650 Dana Reyes (dentro de la unidad) y después AB650 Sam Okafor (fuera). Dana debe obtener confirmación; Sam debe recibir una denegación. Ambos están habilitados exclusivamente durante la prueba. Si la prueba falla, verifica la sesión, las asignaciones efectivas y la membresía. La mera visibilidad del botón no demuestra autorización. No publiques contraseñas temporales; si se expone una, cámbiala como administrador antes de deshabilitar la cuenta.

## Cierre

Cierra InPrivate. Desde PowerShell con el instructor:

```powershell
& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Verify
& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Reset -Apply
& $script -Tenant $tenant -HelpdeskAlias $alias -Mode Verify
```

Si se interrumpe la habilitación o la prueba, ejecuta Reset cuanto antes. Si el script se bloquea por cambios ajenos al escenario, deshabilita manualmente las dos cuentas de prueba y retira solo la asignación exacta del demo desde Entra. Conserva cualquier otro rol. El modo Verify es de solo lectura; no realiza ni acredita el reset de contraseña manual.

## Evidencia y límites

La unidad, los cuatro miembros, la asignación limitada, el reset exitoso de Dana, la denegación comunicada por el instructor para Sam, la retirada del rol de prueba y la deshabilitación de ambas cuentas fueron verificados paso a paso en el tenant de práctica. Se conserva la unidad y sus miembros. El script consolidado no se ha ejecutado de extremo a extremo en Windows. Los gráficos y el simulador son didácticos y no consultan el tenant.

## Referencias oficiales

- [Unidades administrativas](https://learn.microsoft.com/entra/identity/role-based-access-control/administrative-units)
- [Roles asignables a unidades](https://learn.microsoft.com/entra/identity/role-based-access-control/admin-units-assign-roles)
- [Crear asignación de rol](https://learn.microsoft.com/graph/api/rbacapplication-post-roleassignments)
- [Agregar miembros](https://learn.microsoft.com/graph/api/administrativeunit-post-members)
- [Actualizar usuario](https://learn.microsoft.com/graph/api/user-update)
