# Demo 03.3 — Contactos externos e invitados B2B

Contacto real de Exchange, invitación B2B, diagnóstico de reglas y simulación del flujo.

## Abrir guía

Desde la raíz del curso:

```powershell
Start-Process .\lab-03\template\demo-03-contactos-b2b\index.html
```

O desde la carpeta del demo: `Start-Process .\index.html`.

Introduce el dominio real en el índice o en la página. No utilices el marcador de ejemplo. Selecciona la carpeta actual de PowerShell antes de copiar. No ingreses credenciales en la página.

## PowerShell

Requisitos: tenant de práctica autorizado, Windows PowerShell 5.1, módulo Microsoft.Graph.Authentication para Graph. Para Contact utiliza ExchangeOnlineManagement en una ventana separada. Si hay conflictos de autenticación/ensamblados, abre una sesión con `powershell.exe -NoProfile`. Inspecciona el script antes de ejecutarlo.

Desde la raíz del curso, ejecuta cada modo por separado. Los modos de escritura requieren `-Apply` y confirmación explícita. Sustituye los marcadores locales:

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
$admin = Read-Host 'UPN administrador de Exchange del tenant'
& '.\lab-03\template\demo-03-contactos-b2b\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Contact -Apply -Admin $admin
& '.\lab-03\template\demo-03-contactos-b2b\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Guest -Apply
& '.\lab-03\template\demo-03-contactos-b2b\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Policy
& '.\lab-03\template\demo-03-contactos-b2b\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Summary
```

Desde la carpeta del demo, reemplaza la ruta del script por `.\scripts\Invoke-ExternalDemo.ps1`.

## Evidencia y límites

Contacto verificado. La invitación al dominio ficticio devolvió 403; no se confirmó la causa exacta ni la creación del invitado. La política general y el inventario fueron consultados; la agrupación corregida forma parte de esta versión. No cambies defensas ni uses direcciones de terceros. Simulación didáctica, no sesión real de invitados.

## Explicación docente

¿Por qué un contacto puede existir y una invitación B2B ser rechazada? Son objetos y controles distintos.

## Referencias

- [Contactos de correo — Exchange Online](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-mail-contacts)
- [Invitaciones — Microsoft Graph](https://learn.microsoft.com/graph/api/invitation-post)
- [Configuración de colaboración externa](https://learn.microsoft.com/entra/external-id/external-collaboration-settings-configure)
