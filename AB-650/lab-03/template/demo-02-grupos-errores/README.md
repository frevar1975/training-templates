# Demo 03.2 — Grupos de seguridad y errores

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-03\template\demo-02-grupos-errores`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-GroupsDemo.ps1','data\new-hires.csv')) {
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

**Prerrequisito específico:** Completa Demo 03.1 antes. El CSV contiene el conjunto autorizado; no borres cuentas existentes al limpiar la prueba temporal.


Membresías de prueba, lote con UPN duplicado y limpieza segura del usuario temporal.

## Abrir guía

Desde la carpeta de este demo (realiza Paso 0): `Start-Process .\index.html`.

O desde la carpeta del demo: `Start-Process .\index.html`.

Introduce el dominio real en el índice o en la página. No utilices el marcador de ejemplo. Los botones de copia preparan la carpeta automáticamente. No ingreses credenciales en la página.

## PowerShell

Requisitos: tenant de práctica autorizado, Windows PowerShell 5.1, módulo Microsoft.Graph.Authentication para Graph. Si hay conflictos de autenticación/ensamblados, abre una sesión con `powershell.exe -NoProfile`. Inspecciona el script antes de ejecutarlo.

Desde la carpeta del demo, ejecuta cada modo por separado. Los modos de escritura requieren `-Apply` y confirmación explícita. Sustituye los marcadores locales:

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
& '.\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Group -Apply
& '.\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Members -Apply
& '.\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Verify
& '.\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Negative -Apply
& '.\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Cleanup -Apply -RunFile 'RUTA-JSON-LOCAL'
```

Las rutas mostradas ya corresponden a la carpeta del demo.

Para Cleanup utiliza únicamente la ruta JSON local generada por Negative cuando fue interrumpido. No publiques ese registro. El modo Negative genera un alias temporal nuevo y solicita eliminar sólo su identidad; si la creación no fue confirmada, verifica primero por UPN. No borra permanentemente elementos de la papelera.

## Evidencia y límites

Probados el grupo y sus membresías, un lote con error y éxito, la eliminación del usuario temporal y la conservación de las identidades originales. Esta versión consolidada aún no se ha ejecutado de extremo a extremo.

## Explicación docente

¿Por qué una fila incorrecta no impide procesar la siguiente? El try/catch se aplica a cada solicitud individual.

## Referencias

- [Crear grupo — Microsoft Graph](https://learn.microsoft.com/graph/api/group-post-groups)
- [Eliminar usuario — Microsoft Graph](https://learn.microsoft.com/graph/api/user-delete)
