# Demo 03.1 — Alta masiva de identidades

Validación CSV, creación de cuentas deshabilitadas y verificación por Object ID.

## Abrir guía

Desde la raíz del curso:

```powershell
Start-Process .\lab-03\template\demo-01-onboarding\index.html
```

O desde la carpeta del demo: `Start-Process .\index.html`.

Introduce el dominio real en el índice o en la página. No utilices el marcador de ejemplo. Selecciona la carpeta actual de PowerShell antes de copiar. No ingreses credenciales en la página.

## PowerShell

Requisitos: tenant de práctica autorizado, Windows PowerShell 5.1, módulo Microsoft.Graph.Authentication para Graph. Si hay conflictos de autenticación/ensamblados, abre una sesión con `powershell.exe -NoProfile`. Inspecciona el script antes de ejecutarlo.

Desde la raíz del curso, ejecuta cada modo por separado. Los modos de escritura requieren `-Apply` y confirmación explícita. Sustituye los marcadores locales:

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
& '.\lab-03\template\demo-01-onboarding\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Validate
& '.\lab-03\template\demo-01-onboarding\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Inventory
& '.\lab-03\template\demo-01-onboarding\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Create -Apply
& '.\lab-03\template\demo-01-onboarding\scripts\Invoke-Onboarding.ps1' -Tenant $tenant -Mode Verify
```

Desde la carpeta del demo, reemplaza la ruta del script por `.\scripts\Invoke-Onboarding.ps1`.

## Evidencia y límites

El alta y lectura de las cuentas de prueba se verificaron durante la preparación. El script consolidado debe probarse en el tenant de práctica antes de impartirlo.

## Explicación docente

¿Puede existir una identidad sin iniciar sesión ni tener licencia? Sí: existencia, acceso y licenciamiento son estados distintos.

## Referencias

- [Crear usuario — Microsoft Graph](https://learn.microsoft.com/graph/api/user-post-users)
