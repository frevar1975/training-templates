# AB-650 · Demo 00.2 — Usuarios y grupos

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-00\template\demo-02-identidades`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Preparar-Identidades.ps1','config.example.json')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Graph.Authentication','Microsoft.Graph.Users','Microsoft.Graph.Users.Actions','Microsoft.Graph.Identity.DirectoryManagement','Microsoft.Graph.Groups')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Comprueba que config.local.json existe, revisa sus alias, ubicación de uso y las licencias pendientes. Si no hay capacidad, ajusta el escenario con el instructor o asigna licencias disponibles antes de repetir. No elimines otras asignaciones para satisfacer el laboratorio.

Plantilla maestra reutilizable.

## Inicio
Abre `index.html` desde el centro de demos o directamente. Los ejemplos son completamente ficticios, no datos ni resultados de un tenant real.

Los módulos requeridos son Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Users.Actions, Microsoft.Graph.Identity.DirectoryManagement y Microsoft.Graph.Groups. Usa una cuenta autorizada en un entorno de laboratorio con licenciamiento adecuado. E5 Developer está limitado a desarrollo y pruebas de aplicaciones.

## Configurar
Crea `config.local.json` desde `config.example.json` solo si todavía no existe, adapta los usuarios, alias, ubicación real aplicable, SKU y grupos al escenario autorizado. Para el Lab 0 oficial revisa los nombres de prueba y membresías de las instrucciones oficiales proporcionadas por tu centro; no publiques tu manifiesto local. No incluyas contraseñas. El script identifica un UPN exacto y avisa si detecta otro usuario con el mismo nombre, sin cambiarlo.

```powershell
if (!(Test-Path -LiteralPath '.\config.local.json' -PathType Leaf)) {
    Copy-Item -LiteralPath '.\config.example.json' -Destination '.\config.local.json' -ErrorAction Stop
} else {
    Write-Host '[OK] Se conserva config.local.json existente'
}
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
.\scripts\Preparar-Identidades.ps1 -TenantDomain $tenant -Etapa Inventario
```

## Ejecutar por etapas
Primero usa los comandos **sin -Apply** (vista previa). Para cambios autorizados, repite la etapa con `-Apply`; el script solicita confirmación por objeto. Puedes agregar `-WhatIf` para simular la intervención. Ejecuta las etapas una a una:

```powershell
.\scripts\Preparar-Identidades.ps1 -TenantDomain $tenant -Etapa CrearUsuarios
.\scripts\Preparar-Identidades.ps1 -TenantDomain $tenant -Etapa AsignarLicencias
.\scripts\Preparar-Identidades.ps1 -TenantDomain $tenant -Etapa CrearGrupos
.\scripts\Preparar-Identidades.ps1 -TenantDomain $tenant -Etapa AsignarMiembros
.\scripts\Preparar-Identidades.ps1 -TenantDomain $tenant -Etapa Inventario
```

El script trabaja por fases; no elimina usuarios/grupos, no cambia contraseñas existentes, no retira licencias, no asigna roles. Evita grupos dinámicos, con correo o asignables a roles. Revisa todos los existentes antes de reutilizarlos. Para el laboratorio posterior comprueba también el atributo de departamento indicado por el material oficial; no se modifica automáticamente. Comprueba la sesión activa (Get-MgContext) antes de interpretar cualquier resultado.

Los comandos manuales constituyen la guía; el nuevo script parametrizado debe probarse en un tenant de práctica antes de utilizarse en una clase.

## Referencias
- [Crear usuario](https://learn.microsoft.com/graph/api/user-post-users)
- [Crear grupo](https://learn.microsoft.com/powershell/module/microsoft.graph.groups/new-mggroup)
- [Asignar licencias](https://learn.microsoft.com/microsoft-365/admin/manage/assign-licenses-to-users)
- [Agregar miembro](https://learn.microsoft.com/powershell/module/microsoft.graph.groups/new-mggroupmemberbyref)
