# AB-650 · Demo 02.3 — Gobierno de Copilot en reuniones

**Objetivo:** comparar una política personalizada con la opción de transcripción guardada obligatoria, asignarla temporalmente a Megan Bowen y retirar esa asignación sin modificar Global.

## Iniciar

Desde esta carpeta:

```powershell
Start-Process .\index.html
```

Aplica el dominio de tu tenant en el formulario. Ejecuta PowerShell desde **esta misma carpeta**. Reutiliza una sesión autorizada de MicrosoftTeams o abre una sesión limpia e importa el módulo; inicia sesión con el administrador de Teams autorizado. En caso de problemas de WAM, la autenticación por dispositivo puede utilizarse únicamente si la organización la permite. No compartas códigos de inicio de sesión, credenciales ni datos de tu tenant.

## Ciclo reproducible

```powershell
$tenant = "tu-tenant.onmicrosoft.com"
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Prepare
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Begin
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Harden
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Assign
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Status
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Reset
.\scripts\Invoke-CopilotMeetingPolicyDemo.ps1 -Tenant $tenant -Action Status
```

Ejecuta cada acción por separado y revisa el resultado antes de avanzar.

- **Prepare:** crea o identifica la política de laboratorio; conserva su configuración si existe.
- **Begin:** opcional para repetir el contraste. Solo modifica la política dedicada si no tiene asignaciones directas ni de grupo. Confirma con YES.
- **Harden:** cambia Copilot a `EnabledWithTranscript` y permite transcripción.
- **Assign:** comprueba que Megan no tiene otra asignación y pide confirmación antes de asignar la política completa. Esta política no es una superposición de configuraciones individuales.
- **Reset:** retira exclusivamente la asignación directa de la política de la demo; no elimina la política ni cambia Global. Confirma con YES; comprueba que Megan vuelve a no tener asignación directa. Si hay una política por grupo, la efectiva puede depender de ella.
- **Status:** inspecciona Global, la política dedicada y el usuario. Espera la propagación si fuese necesario.

## Evidencia del ensayo

Se confirmó el cambio de Enabled a EnabledWithTranscript, su representación en Teams Admin Center (On with saved transcript required), la asignación directa de Megan y su retirada. La comparación del nombre devuelto por Teams PowerShell inicialmente falló aunque se veía igual; el script convierte el valor a string, elimina espacios y normaliza el prefijo Tag:. Global no se cambió.

La configuración y retirada fueron verificadas manualmente; el script integrado, incluidas sus comprobaciones de inventario, requiere validación en el entorno de cada instructor. No se probó una reunión real con Copilot ni se verificó una licencia de Copilot para Megan. El simulador de la página es didáctico y no llama a Microsoft 365.

## Referencias

- [Administrar Copilot en reuniones de Teams](https://learn.microsoft.com/en-us/microsoftteams/copilot-teams-transcription)
- [Grant-CsTeamsMeetingPolicy](https://learn.microsoft.com/powershell/module/microsoftteams/grant-csteamsmeetingpolicy)
- [Get-CsUserPolicyAssignment](https://learn.microsoft.com/powershell/module/microsoftteams/get-csuserpolicyassignment)
