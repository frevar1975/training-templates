# AB-650 · Demo 00.2 — Usuarios y grupos
Plantilla maestra reutilizable.

## Inicio
Abre `index.html` desde el centro de demos o directamente. Los ejemplos son completamente ficticios, no datos ni resultados de un tenant real.

Los módulos requeridos son Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Users.Actions, Microsoft.Graph.Identity.DirectoryManagement y Microsoft.Graph.Groups. Usa una cuenta autorizada en un entorno de laboratorio con licenciamiento adecuado. E5 Developer está limitado a desarrollo y pruebas de aplicaciones.

## Configurar
Copia `config.example.json` como `config.local.json`, adapta los usuarios, alias, ubicación real aplicable, SKU y grupos al escenario autorizado. Para el Lab 0 oficial revisa los nombres de prueba y membresías de las instrucciones oficiales proporcionadas por tu centro; no publiques tu manifiesto local. No incluyas contraseñas. El script identifica un UPN exacto y avisa si detecta otro usuario con el mismo nombre, sin cambiarlo.

```powershell
Copy-Item .\config.example.json .\config.local.json
$tenant = "TU-TENANT.onmicrosoft.com"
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
