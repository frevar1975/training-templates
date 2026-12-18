# AB-650 · Demo 00.1 — Diagnóstico y administración de licencias
Plantilla maestra reutilizable del curso AB-650, independiente del centro, fecha y tenant. Guía docente en español. Duración sugerida: 15–20 minutos. **No es el Lab 0 oficial completo**: prepara el tenant antes de configurar usuarios, grupos, SharePoint y auditoría.

## Ejecutar
Descomprime el ZIP y abre `index.html` directamente en el navegador. No requiere servidor ni conexión para visualizar el contenido. Los comandos sí requieren acceso a Microsoft Graph e Internet. El checklist se guarda localmente en el navegador cuando lo permite.

## Requisitos
- Windows PowerShell 5.1 o PowerShell 7.
- Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement, Microsoft.Graph.Users.Actions (este último solo para la retirada).
- Una cuenta autorizada. Las consultas piden User.Read.All y Organization.Read.All. La retirada solicita LicenseAssignment.ReadWrite.All y requiere autorización administrativa.
- Sustituye el dominio de ejemplo por tu dominio y confirma las cuentas exactas. Utiliza un entorno autorizado para las prácticas del alumnado. E5 Developer está restringido al desarrollo y pruebas de aplicaciones; no es una licencia general de capacitación.

## Scripts
Desde la carpeta del proyecto, en PowerShell:

```powershell
.\scripts\01-Inventario.ps1 -TenantDomain "TU-TENANT.onmicrosoft.com"
```

Vista previa: no realiza cambios, muestra solo usuarios con asignación directa del SKU seleccionado. Sustituye los UPN de ejemplo por cuentas autorizadas.

```powershell
.\scripts\02-LiberarE5.ps1 -TenantDomain "TU-TENANT.onmicrosoft.com" -UserPrincipalNames @("prueba01@TU-TENANT.onmicrosoft.com")
```

Aplicación deliberada: agrega `-Apply`. Confirma cada retirada. También se admite `-WhatIf` con `-Apply` para simular las operaciones. El script omite la propia cuenta conectada y las asignaciones heredadas de grupos; no elimina usuarios ni otros SKU.

Antes de ejecutar, verifica continuidad del acceso, retención y datos relevantes; retirar licencias puede deshabilitar servicios y afectar la conservación de correo. No compartas contraseñas, tokens, UPN reales ni identificadores de tenant en GitHub.

## Escenario didáctico (datos ficticios)
Ejemplo: 25 licencias totales, 18 asignadas antes y 14 después de retirar 4 asignaciones directas autorizadas; 11 libres al final. Estas cifras son inventadas para ejemplificar el concepto, no corresponden a un tenant real. Los scripts se deben revisar y probar en un entorno controlado antes de aplicar cambios.

## Referencias oficiales
- [Instalar Microsoft Graph PowerShell](https://learn.microsoft.com/powershell/microsoftgraph/installation)
- [Autenticación](https://learn.microsoft.com/powershell/microsoftgraph/authentication-commands)
- [Asignar o retirar licencias](https://learn.microsoft.com/microsoft-365/admin/manage/remove-licenses-from-users)
- [Set-MgUserLicense](https://learn.microsoft.com/powershell/module/microsoft.graph.users.actions/set-mguserlicense)
- [Términos de Microsoft 365 Developer](https://learn.microsoft.com/office/developer-program/terms-and-conditions)
