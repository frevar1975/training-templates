# Demo 03.2 — Grupos de seguridad y errores

Membresías de prueba, lote con UPN duplicado y limpieza segura del usuario temporal.

## Abrir guía

Desde la raíz del curso:

```powershell
Start-Process .\lab-03\template\demo-02-grupos-errores\index.html
```

O desde la carpeta del demo: `Start-Process .\index.html`.

Introduce el dominio real en el índice o en la página. No utilices el marcador de ejemplo. Selecciona la carpeta actual de PowerShell antes de copiar. No ingreses credenciales en la página.

## PowerShell

Requisitos: tenant de práctica autorizado, Windows PowerShell 5.1, módulo Microsoft.Graph.Authentication para Graph. Si hay conflictos de autenticación/ensamblados, abre una sesión con `powershell.exe -NoProfile`. Inspecciona el script antes de ejecutarlo.

Desde la raíz del curso, ejecuta cada modo por separado. Los modos de escritura requieren `-Apply` y confirmación explícita. Sustituye los marcadores locales:

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
& '.\lab-03\template\demo-02-grupos-errores\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Group -Apply
& '.\lab-03\template\demo-02-grupos-errores\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Members -Apply
& '.\lab-03\template\demo-02-grupos-errores\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Verify
& '.\lab-03\template\demo-02-grupos-errores\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Negative -Apply
& '.\lab-03\template\demo-02-grupos-errores\scripts\Invoke-GroupsDemo.ps1' -Tenant $tenant -Mode Cleanup -Apply -RunFile 'RUTA-JSON-LOCAL'
```

Desde la carpeta del demo, reemplaza la ruta del script por `.\scripts\Invoke-GroupsDemo.ps1`.

Para Cleanup utiliza únicamente la ruta JSON local generada por Negative cuando fue interrumpido. No publiques ese registro. El modo Negative genera un alias temporal nuevo y solicita eliminar sólo su identidad; si la creación no fue confirmada, verifica primero por UPN. No borra permanentemente elementos de la papelera.

## Evidencia y límites

Probados el grupo y sus membresías, un lote con error y éxito, la eliminación del usuario temporal y la conservación de las identidades originales. Esta versión consolidada aún no se ha ejecutado de extremo a extremo.

## Explicación docente

¿Por qué una fila incorrecta no impide procesar la siguiente? El try/catch se aplica a cada solicitud individual.

## Referencias

- [Crear grupo — Microsoft Graph](https://learn.microsoft.com/graph/api/group-post-groups)
- [Eliminar usuario — Microsoft Graph](https://learn.microsoft.com/graph/api/user-delete)
