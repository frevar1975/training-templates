# AB-650 · Demo 02.3 — Gobierno de Copilot en reuniones

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-02\template\demo-03-copilot`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-CopilotMeetingPolicyDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('MicrosoftTeams')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Comprueba la política Global, las cuentas y la asignación efectiva. Retira únicamente la asignación de prueba; la política no sustituye la licencia de Copilot.


**Objetivo:** comparar una política personalizada con la opción de transcripción guardada obligatoria, asignarla temporalmente a Megan Bowen y retirar esa asignación sin modificar Global.

## Iniciar

Desde esta carpeta:

```powershell
Start-Process .\index.html
```

Aplica el dominio de tu tenant en el formulario. Ejecuta PowerShell desde **esta misma carpeta**. Reutiliza una sesión autorizada de MicrosoftTeams o abre una sesión limpia e importa el módulo; inicia sesión con el administrador de Teams autorizado. En caso de problemas de WAM, la autenticación por dispositivo puede utilizarse únicamente si la organización la permite. No compartas códigos de inicio de sesión, credenciales ni datos de tu tenant.

## Ciclo reproducible

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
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


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Consultar línea base (Lectura)

- **Ruta:** [Teams admin center](https://admin.teams.microsoft.com/) → Meetings → Meeting policies → Global; Users → Manage users → Megan → Policies.
- **En pantalla:** Revisa Copilot y Transcription de Global. En Megan verifica política directa y de grupo; si tiene otra asignación, detente.
- **Evidencia:** Línea base y ausencia de asignación conflictiva.
- [Documentación oficial: Asignar y retirar políticas de Teams](https://learn.microsoft.com/en-us/microsoftteams/assign-policies-users-and-groups).

### Paso 2 — Crear política (Acción alternativa)

- **Ruta:** [Teams admin center](https://admin.teams.microsoft.com/) → Meetings → Meeting policies → Add.
- **En pantalla:** Crea AB650-DealRoom-Copilot con descripción AB650 Lab 2 - Copilot reproducible, o revisa la existente; no edites Global.
- **Evidencia:** Política personalizada dedicada.
- [Documentación oficial: Copilot en reuniones](https://learn.microsoft.com/en-us/microsoftteams/copilot-teams-transcription).

### Paso 3 — Exigir transcripción guardada (Acción alternativa)

- **Ruta:** [Teams admin center](https://admin.teams.microsoft.com/) → Meetings → Meeting policies → AB650-DealRoom-Copilot → Recording and transcription / AI.
- **En pantalla:** Activa Transcription y elige en Copilot On with saved transcript required. Guarda solo la política de prueba.
- **Evidencia:** Configuración del portal coincide con EnabledWithTranscript y AllowTranscription=True.
- [Documentación oficial: Copilot en reuniones](https://learn.microsoft.com/en-us/microsoftteams/copilot-teams-transcription).

### Paso 4 — Asignar a Megan (Acción alternativa)

- **Ruta:** [Teams admin center](https://admin.teams.microsoft.com/) → Users → Manage users → Megan Bowen → Policies → Edit / Assign.
- **En pantalla:** Asigna AB650-DealRoom-Copilot como Meeting policy solo si se confirmó ausencia de otra política y se autorizó la asignación directa.
- **Evidencia:** Nueva política directa visible tras propagación.
- [Documentación oficial: Asignar y retirar políticas de Teams](https://learn.microsoft.com/en-us/microsoftteams/assign-policies-users-and-groups).

### Paso 5 — Explicar experiencia del organizador (Parcial)

- **Ruta:** [Microsoft Teams web](https://teams.microsoft.com/) → Teams → Calendario → Reunión de prueba → Opciones de reunión.
- **En pantalla:** Si Megan cuenta con las licencias necesarias, inspecciona las opciones elegibles de Copilot y transcripción; no grabes a terceros ni afirmes que Copilot funciona sin probarlo. Usa el simulador si no hay licencia.
- **Evidencia:** Política vs experiencia de reunión distinguidas; resultado real depende de licencia.
- [Documentación oficial: Copilot en reuniones](https://learn.microsoft.com/en-us/microsoftteams/copilot-teams-transcription).

### Paso 6 — Retirar asignación (Acción alternativa)

- **Ruta:** [Teams admin center](https://admin.teams.microsoft.com/) → Users → Manage users → Megan → Policies → Meeting policy → Remove.
- **En pantalla:** Quita exclusivamente la asignación directa AB650-DealRoom-Copilot y confirma; revisa asignación por grupo/Global que resulte efectiva. No borres la política.
- **Evidencia:** Sin asignación directa de prueba, Global intacta.
- [Documentación oficial: Asignar y retirar políticas de Teams](https://learn.microsoft.com/en-us/microsoftteams/assign-policies-users-and-groups).
