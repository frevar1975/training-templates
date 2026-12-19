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


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Inspeccionar identidades (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Allan, Dana y Sam → Roles asignados.
- **En pantalla:** Comprueba estado, licencias y roles; abre Unidades administrativas para ver alcance actual. La lectura de roles transitivos completa requiere Graph.
- **Evidencia:** Identidades y conflictos de roles identificados.
- [Documentación oficial: Unidades administrativas](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/admin-units-manage).

### Paso 2 — Crear unidad y miembros (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Roles y administradores → Unidades administrativas → Agregar → AB650-L3-Regional-Operations → Usuarios.
- **En pantalla:** Crea solo si falta, con la descripción AB650 Lab 3 - Delegacion Helpdesk reproducible. Agrega Priya, Jamie, Alex y Dana. Excluye Sam y verifica que no haya otros miembros antes de delegar.
- **Evidencia:** Dana dentro, Sam fuera; no incluir cuentas administrativas ajenas.
- [Documentación oficial: Miembros de unidades administrativas](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/admin-units-members-add).

### Paso 3 — Delegar Helpdesk (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Unidades administrativas → AB650-L3-Regional-Operations → Roles y administradores → Helpdesk Administrator → Agregar asignaciones.
- **En pantalla:** Selecciona Allan (alias configurado) solo para el alcance de esa unidad. No concedas el rol globalmente.
- **Evidencia:** Asignación Helpdesk con ámbito específico.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).

### Paso 4 — Habilitar cuentas de prueba (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Usuarios → Dana y Sam → Propiedades → Administrar estado.
- **En pantalla:** Habilita temporalmente solo las dos cuentas de prueba, sin licencias ni roles. Verifica sus estados y pertenencias.
- **Evidencia:** Ambas activas; alcance distinto.
- [Documentación oficial: Crear y administrar usuarios](https://learn.microsoft.com/en-us/entra/fundamentals/how-to-create-delete-users).

### Paso 5 — Probar alcance delegado (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Sesión InPrivate como Allan → Usuarios → Dana → Restablecer contraseña; Sam → Restablecer contraseña.
- **En pantalla:** Como Allan, prueba reset de Dana y Sam exclusivamente con las cuentas del escenario. Confirma éxito dentro de la unidad y denegación fuera. No muestres contraseñas temporales en capturas.
- **Evidencia:** Dana: éxito; Sam: no autorizado, si la configuración coincide.
- [Documentación oficial: Restablecer contraseña](https://learn.microsoft.com/en-us/entra/fundamentals/users-reset-password-azure-portal).

### Paso 6 — Verificar alcance (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Administrador → Unidades administrativas → Usuarios y Roles y administradores.
- **En pantalla:** Comprueba que Dana sigue dentro, Sam fuera y que el rol pertenece a Allan dentro de la unidad. Consulta estados de usuarios.
- **Evidencia:** Rol, pertenencias y estados consistentes.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).

### Paso 7 — Reiniciar delegación (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Unidades administrativas → Helpdesk Administrator → Quitar asignación de Allan; Usuarios → Dana y Sam → Bloquear inicio.
- **En pantalla:** Retira solo la asignación creada por el ejercicio y deshabilita ambas cuentas de prueba restaurando la línea base; conserva unidad y miembros.
- **Evidencia:** Rol temporal ausente y Dana/Sam bloqueados.
- [Documentación oficial: Asignaciones de roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/manage-roles-portal).
