# Demo 03.1 — Alta masiva de identidades

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-03\template\demo-01-onboarding`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-Onboarding.ps1','data\new-hires.csv')) {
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

**Prerrequisito específico:** El CSV data/new-hires.csv es el insumo. Valida antes de crear; las cuentas permanecen deshabilitadas según el escenario.


Validación CSV, creación de cuentas deshabilitadas y verificación por Object ID.

## Abrir guía

Desde la carpeta de este demo (realiza Paso 0): `Start-Process .\index.html`.

O desde la carpeta del demo: `Start-Process .\index.html`.

Introduce el dominio real en el índice o en la página. No utilices el marcador de ejemplo. Los botones de copia preparan la carpeta automáticamente. No ingreses credenciales en la página.

## PowerShell

Requisitos: tenant de práctica autorizado, Windows PowerShell 5.1, módulo Microsoft.Graph.Authentication para Graph. Si hay conflictos de autenticación/ensamblados, abre una sesión con `powershell.exe -NoProfile`. Inspecciona el script antes de ejecutarlo.

Desde la carpeta del demo, ejecuta cada modo por separado. Los modos de escritura requieren `-Apply` y confirmación explícita. Sustituye los marcadores locales:

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
& '.\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Validate
& '.\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Inventory
& '.\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Create -Apply
& '.\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Verify
```

Las rutas mostradas ya corresponden a la carpeta del demo.

## Evidencia y límites

El alta y lectura de las cuentas de prueba se verificaron durante la preparación. El script consolidado debe probarse en el tenant de práctica antes de impartirlo.

## Explicación docente

¿Puede existir una identidad sin iniciar sesión ni tener licencia? Sí: existencia, acceso y licenciamiento son estados distintos.

## Referencias

- [Crear usuario — Microsoft Graph](https://learn.microsoft.com/graph/api/user-post-users)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Validar archivo (Parcial)

- **Ruta:** Explorador / simulador local → Explorador → data/new-hires.csv → Editor de texto o Excel.
- **En pantalla:** Revisa alias y nombres; usa el comando para validación completa. Si deseas alta masiva vía Entra, descarga su propia plantilla desde Usuarios > Bulk create; este CSV no se sube tal cual.
- **Evidencia:** Cinco filas únicas; no incluir contraseñas en el repositorio.
- [Documentación oficial: Alta masiva y plantilla CSV](https://learn.microsoft.com/en-us/entra/identity/users/users-bulk-add).

### Paso 2 — Consultar directorio (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Todos los usuarios → Buscar UPN.
- **En pantalla:** Busca cada uno de los cinco UPN exactos del CSV y comprueba si existen. No confundir nombre visible con identidad única.
- **Evidencia:** Inventario de faltantes y existentes.
- [Documentación oficial: Crear y administrar usuarios](https://learn.microsoft.com/en-us/entra/fundamentals/how-to-create-delete-users).

### Paso 3 — Crear solo faltantes (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Nuevo usuario → Crear usuario.
- **En pantalla:** Por cada fila ausente, usa nombre y UPN del CSV, departamento AB650 Lab 3 y desmarca Account enabled para mantener la cuenta bloqueada. No asignes licencia ni roles. En Bulk create usa la plantilla oficial, no el CSV del demo; si no garantiza cuentas deshabilitadas, usa alta individual.
- **Evidencia:** Cada cuenta existe y permanece bloqueada, sin licencia.
- [Documentación oficial: Crear y administrar usuarios](https://learn.microsoft.com/en-us/entra/fundamentals/how-to-create-delete-users).

### Paso 4 — Verificar por usuario (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Cuenta de prueba → Información general y Propiedades.
- **En pantalla:** Revisa UPN, Object ID, estado de cuenta, departamento, roles y licencias; compara con CSV, anotando solo IDs localmente.
- **Evidencia:** Cinco cuentas previstas, sin acceso activo ni licenciamiento.
- [Documentación oficial: Crear y administrar usuarios](https://learn.microsoft.com/en-us/entra/fundamentals/how-to-create-delete-users).
