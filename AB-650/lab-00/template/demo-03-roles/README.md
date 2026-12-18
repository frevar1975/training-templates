# AB-650 · Demo 00.3 — Roles administrativos reproducibles

Plantilla maestra reutilizable.

## Escenario
Demostración de mínimo privilegio basada en una identidad ficticia dedicada, deshabilitada, y una unidad administrativa vacía. El único rol del escenario es Helpdesk Administrator, delimitado a esa unidad. No se concede Global Administrator, no se habilita acceso y no se eliminan usuarios, unidades ni roles ajenos. Las cifras y nombres de ejemplo no representan datos de un tenant real.

## Preparación inicial (una sola vez)
En un entorno autorizado y aislado para pruebas, crea una identidad de ejemplo como usuario con inicio de sesión bloqueado y una unidad administrativa dedicada **sin miembros**. Asigna únicamente la licencia que corresponda a Entra ID P1/P2 y valida su provisionamiento. Al crear el usuario, usa una contraseña temporal única, no la almacenes en GitHub y mantén la cuenta deshabilitada. Puedes configurar estos recursos desde [Microsoft Entra](https://entra.microsoft.com). Los nombres de ejemplo no tienen que coincidir con tus nombres reales; pásalos como parámetros.

Requisitos: módulos Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement y Microsoft.Graph.Identity.Governance. Cuenta con roles de administración autorizados para la operación. Licencia Entra ID P1/P2 apropiada para la delegación. E5 Developer no es una licencia de capacitación general.

## Ejecutar el demo
Abre `index.html` desde el panel central. Desde la carpeta del demo:

```powershell
$tenant = "TU-TENANT.onmicrosoft.com"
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
