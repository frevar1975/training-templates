# Demo 03.5 — Privileged Identity Management (PIM)

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-03\template\demo-05-pim`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-PimDemo.ps1','scripts\Restore-PimDemo.ps1')) {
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

**Prerrequisito específico:** Usa ventanas separadas por actor, vuelve a comprobar /me, MFA, aprobación y archivo de ejecución. Conserva respaldo/estado en LOCALAPPDATA hasta restaurar reglas y CA; no compartas JSON de estado ni códigos.


**Problema → solución → demo.** Una persona necesita revisar el Centro de mensajes sin acceso administrativo permanente. Un administrador configura la elegibilidad y una segunda identidad decide si autoriza cuatro horas de acceso. El solicitante devuelve el privilegio antes de vencer.

## Abrir la guía

Desde la carpeta de este demo (realiza Paso 0): `Start-Process .\index.html`. El panel central transmite el dominio; introduce también el alias del administrador y los tres alias de prueba. No pegues contraseñas, tokens, códigos MFA, QR ni los JSON locales en Git.

## Prerrequisitos y límites

- Tenant de laboratorio autorizado y aislado; Microsoft Entra ID P2 / entitlement PIM para quienes lo necesitan. Cuentas ficticias habilitadas con licencia: solicitante JoniS, aprobadoras LynneR y PattiF (aliases configurables); administrador diferente. No usar un administrador como solicitante.
- Windows PowerShell 5.1 con Microsoft.Graph.Authentication. Si existen colisiones de ensamblados, usa `powershell.exe -NoProfile` e instala/actualiza Graph en una sesión aislada. El script exige autenticación delegada e identidad correcta; WAM puede reutilizar sesiones. No compartas códigos de dispositivo.
- Solo usar Message Center Reader si la inspección confirma que no existen asignaciones ni solicitudes pendientes de terceros; la política del rol tiene alcance de tenant. Si hay otro flujo de aprobación o contexto de autenticación, detenerse. No modificar producción.
- La aprobación usa Graph **beta** (no soportada para producción). En la prueba real, el servicio exigió adicionalmente `PrivilegedAccess.ReadWrite.AzureAD`, con consentimiento delegado administrativo, aunque la documentación enumera permisos modernos. Aceptar solo si se entiende el alcance en el tenant de práctica, no conceder roles adicionales. El consentimiento de toda la organización persiste.
- Copia original y estado por ejecución en %LOCALAPPDATA%\AB650\PIM; conservarlos para recuperación. `Prepare` sin Apply inspecciona; los cambios requieren `-Apply` y una palabra de confirmación. El archivo predeterminado impide iniciar otro ciclo hasta revisar el anterior. Para otra clase selecciona explícitamente un archivo de ejecución nuevo después del cierre y conserva el anterior.
- Activa MFA con Authenticator. Registrar un método no equivale a satisfacer MFA al autenticarse. No desactivar controles de seguridad para solucionar errores.

## Comandos desde la carpeta del demo

```powershell
$tenant = Read-Host 'Dominio .onmicrosoft.com'
$admin = Read-Host 'Alias del administrador sin dominio'
$script = '.\scripts\Invoke-PimDemo.ps1'
$restore = '.\scripts\Restore-PimDemo.ps1'
$runFile = Join-Path $env:LOCALAPPDATA "AB650\PIM\Demo03-5-$tenant.json"
$cfg = @{Tenant=$tenant;AdminAlias=$admin;RunFile=$runFile;RequesterAlias='JoniS';ApproverAlias='LynneR';SecondApproverAlias='PattiF'}

& $script @cfg -Mode Prepare
& $script @cfg -Mode Prepare -Apply
& $script @cfg -Mode Configure -Apply
& $script @cfg -Mode Eligible -Apply
& $script @cfg -Mode MfaCheck
```

Repite la inicialización de las variables en cada nueva ventana o copia los comandos completos generados por la página. Desde la carpeta individual utiliza `'.\scripts\Invoke-PimDemo.ps1'` y `'.\scripts\Restore-PimDemo.ps1'`.

## MFA y acceso condicional opcional

Si no está registrado Authenticator, abre una ventana InPrivate de Edge como solicitante:

```powershell
Start-Process msedge.exe -ArgumentList '--inprivate','https://mysignins.microsoft.com/security-info'
```

Añade Microsoft Authenticator, escanea personalmente el QR y verifica el registro. No compartas QR ni códigos. Repite MfaCheck; consulta directamente el método porque reportes pueden tardar hasta 36 h. Si el inicio de sesión de Graph ya satisface MFA, no necesitas la CA temporal.

```powershell
& $script @cfg -Mode Activate -Apply
```

Si devuelve `MfaRule`, no existe una solicitud de activación aceptada. Comprueba la identidad, luego considera:

```powershell
& $script @cfg -Mode CA -Apply
```

Este modo crea en report-only, registra su ID, verifica que solo incluya al solicitante y pide confirmación para habilitar; exige MFA para todos los recursos de esa cuenta. Si Security Defaults está habilitado, se detiene. Nunca lo deshabilites para la demo. Si cancelaste después de crear en report-only, revisa el estado registrado y restaura antes de repetir.

Si WAM reutiliza la sesión y persiste el error, con consentimiento del instructor revoca solo las sesiones de la cuenta de prueba (afecta todas sus aplicaciones; puede tardar minutos):

```powershell
$run = Get-Content $runFile -Raw | ConvertFrom-Json
Connect-MgGraph -TenantId $run.TenantId -Scopes 'User.Read','User.Read.All','User.RevokeSessions.All' -LoginHint "$admin@$tenant" -ContextScope Process -ErrorAction Stop
if ((Get-MgContext).Account -ne "$admin@$tenant" -or (Get-MgContext).TenantId -ne $run.TenantId) { throw 'Sesion incorrecta' }
$u = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/v1.0/users/$($run.JoniId)" -ErrorAction Stop
if ($u.userPrincipalName -ne $run.JoniUPN) { throw 'Usuario incorrecto' }
if ((Read-Host 'Escribe REVOCAR para cerrar todas las sesiones del solicitante de prueba') -eq 'REVOCAR') {
    Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/v1.0/users/$($run.JoniId)/revokeSignInSessions" -ErrorAction Stop
}
```

Espera y vuelve a ejecutar Activate con la identidad solicitante y MFA. Si se registró Activation, no la repitas: inspecciona el estado real. Si aparece PendingApprovalProvisioning, espera unos minutos.

## Aprobar, verificar y desactivar

```powershell
& $script @cfg -Mode Approve -Apply
& $script @cfg -Mode Verify
```

Approve se conecta como la primera aprobadora, consulta el ID de aprobación del archivo local y exige que el paso esté asignado a ella. Si aparece Need admin approval, revisa el permiso delegado con el administrador del laboratorio: el cliente verificado es Microsoft Graph Command Line Tools. Autorizar un permiso para toda la organización tiene alcance persistente; si no lo autorizas, usa la alternativa visual sin ampliar permisos. No confundas consentimiento del cliente con asignar un rol a la aprobadora.

Resultado esperado: Completed / Approve y una instancia Activated, aproximadamente cuatro horas. La consulta real de instancias, no la aprobación sola, acredita acceso activo. Espera al menos cinco minutos desde la activación:

```powershell
& $script @cfg -Mode Deactivate -Apply
& $script @cfg -Mode Verify
```

Esperado: selfDeactivate / Revoked; Active=0, Eligible=1.

## Limpieza obligatoria

```powershell
& $script @cfg -Mode RemoveEligibility -Apply
& $script @cfg -Mode Verify
& $restore -RunFile $runFile -AdminUPN "$admin@$tenant"
& $restore -RunFile $runFile -AdminUPN "$admin@$tenant" -Apply
```

Esperado: adminRemove / Revoked y Active=0, Eligible=0. El restaurador muestra las tres reglas que restaurará desde la copia original y la CA de prueba exacta, se detiene si existen asignaciones o solicitudes pendientes, exige RESTAURAR y consulta los valores resultantes. Compara con el original. Si hay un cambio concurrente, no sobrescribas reglas sin investigar. La restauración no elimina métodos MFA ni revoca consentimientos. Cierra las sesiones Graph; revisa el consentimiento adicional en Entra > Aplicaciones empresariales > Microsoft Graph Command Line Tools > Permisos; conserva permisos preexistentes y no revoques toda la aplicación. Si deseas retirar solo un permiso nuevo, usa una revisión administrativa con respaldo previo del grant; no hay automatización de esa operación en esta demo. Retén el registro MFA para futuras prácticas, si la cuenta de prueba sigue autorizada.

**Recuperación de la demostración manual anterior:** el restaurador también admite el archivo original PIM-Run-{GUID}.json que contiene la ruta Backup, más la captura CA-{GUID}.json en la misma carpeta. Selecciona el archivo de esa ejecución de forma explícita, no un JSON de otra práctica. Ejecuta primero sin Apply, revisa el resultado y solo entonces con Apply.

## Alternativa visual (no obligatoria)

En [Entra](https://entra.microsoft.com): Identity Governance > Privileged Identity Management > Microsoft Entra roles > Roles, Settings y My roles. Como solicitante, activa la elegibilidad con MFA; como Lynne, Approve requests; como administrador, verifica Assignments. No aprobar desde el solicitante. Evitar activar dos veces la misma solicitud.

## Evidencia comprobada y limitaciones

En el recorrido manual real se comprobó: elegibilidad, MFA bloqueado y después satisfecho mediante CA, consentimiento delegado, solicitud aceptada, aprobación por la aprobadora autorizada, instancia Activated de aproximadamente cuatro horas, selfDeactivate Revoked, cero activas/una elegible y adminRemove Revoked. El informe de auditoría completo y la restauración de reglas/CA aún requieren verificación. El script consolidado es una reconstrucción de los pasos; no se ha probado de extremo a extremo en Windows. El simulador de la página no consulta Graph ni certifica autorizaciones.

## Preguntas para clase

1. ¿Por qué tener MFA registrado no basta para activar PIM? (La sesión debe satisfacer MFA).
2. ¿Por qué una aprobadora autorizada obtuvo 403? (El cliente carecía del permiso delegado exigido por la API).
3. ¿Qué se conserva después de selfDeactivate? (Elegibilidad, no privilegio activo).

## Fuentes oficiales

- [Configurar roles PIM](https://learn.microsoft.com/entra/id-governance/privileged-identity-management/pim-how-to-change-default-settings)
- [Creación de solicitudes de elegibilidad](https://learn.microsoft.com/graph/api/rbacapplication-post-roleeligibilityschedulerequests)
- [Activación y desactivación de roles](https://learn.microsoft.com/entra/id-governance/privileged-identity-management/pim-how-to-activate-role)
- [Aprobación por Graph beta](https://learn.microsoft.com/entra/id-governance/privileged-identity-management/pim-approval-workflow)
- [Tutorial PowerShell PIM](https://learn.microsoft.com/powershell/microsoftgraph/tutorial-pim)
- [Revocar sesiones](https://learn.microsoft.com/graph/api/user-revokesigninsessions)
- [Permisos Microsoft Graph](https://learn.microsoft.com/graph/permissions-reference)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Inspección inicial (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → ID Governance → Privileged Identity Management → Microsoft Entra roles → Roles → Message Center Reader.
- **En pantalla:** Como administrador, revisa asignaciones activas/elegibles, solicitudes y configuración. Comprueba P2, identidades y ausencia de terceros; si hay asignaciones ajenas, detén el demo.
- **Evidencia:** Rol dedicado al ensayo sin conflictos; estado original documentado.
- [Documentación oficial: Configuración de roles PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-change-default-settings).

### Paso 2 — Registrar respaldo (Parcial)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → PIM → Microsoft Entra roles → Settings → Message Center Reader.
- **En pantalla:** Abre la configuración y documenta duración, requisitos, aprobadores y demás reglas antes de modificar. No existe exportación gráfica equivalente al JSON de recuperación; ejecuta Prepare -Apply en la ruta PowerShell y conserva respaldo.
- **Evidencia:** Reglas originales documentadas; respaldo estructurado solo con script.
- [Documentación oficial: Configuración de roles PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-change-default-settings).

### Paso 3 — Configurar activación (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → PIM → Microsoft Entra roles → Settings → Message Center Reader → Edit.
- **En pantalla:** En Activation configura máximo 4 h, MFA, justificación y aprobación, con Lynne y Patti como aprobadoras; no modifiques otras reglas. Revisa/actualiza. Solo en entorno aislado sin terceros.
- **Evidencia:** Duración 4 h, MFA, justificación y aprobación configuradas.
- [Documentación oficial: Configuración de roles PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-change-default-settings).

### Paso 4 — Crear elegibilidad (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → PIM → Microsoft Entra roles → Roles → Message Center Reader → Add assignments.
- **En pantalla:** Selecciona Joni, ámbito del directorio y tipo Eligible; define fin en 24 horas según escenario y justificación. No crees asignación Active permanente.
- **Evidencia:** Joni aparece en Eligible assignments, sin activación.
- [Documentación oficial: Asignaciones PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-add-role-to-user).

### Paso 5 — Comprobar autenticación fuerte (Lectura)

- **Ruta:** [Información de seguridad (solicitante)](https://mysignins.microsoft.com/security-info) → Mi cuenta → Información de seguridad → Métodos de autenticación.
- **En pantalla:** Como Joni consulta Authenticator y registra personalmente un método si falta. No muestres QR/códigos; el registro no prueba MFA satisfecho. Administrador puede revisar reporte en Entra > Authentication methods.
- **Evidencia:** Método registrado; satisfacción de MFA se verifica al activar.
- [Documentación oficial: Activar y desactivar PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-activate-role).

### Paso 6 — Solicitar activación (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Sesión Joni → ID Governance → PIM → My roles → Eligible assignments → Activate.
- **En pantalla:** Activa Message Center Reader durante 4 h con justificación del escenario; completa MFA y envía. No repitas si hay solicitud pendiente.
- **Evidencia:** My requests muestra pendiente de aprobación o estado de solicitud.
- [Documentación oficial: Activar y desactivar PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-activate-role).

### Paso 7 — Remediar MFA si es necesario (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Administrador → Entra ID → Conditional Access → Policies → Nueva política dedicada.
- **En pantalla:** Solo si falla MfaRule y el escenario lo autoriza, crea AB650-L3-PIM-MFA-<alias del solicitante> en report-only, usuario Joni exclusivamente, todos los recursos, control Require MFA. Revisa alcance, Seguridad predeterminada y respaldo antes de habilitar; nunca deshabilites protecciones globales. Para automatizar restauración, sigue la ruta de script.
- **Evidencia:** Política dedicada y alcance verificado; Joni vuelve a autenticarse con MFA.
- [Documentación oficial: Conditional Access y MFA](https://learn.microsoft.com/en-us/entra/identity/conditional-access/howto-conditional-access-policy-admin-mfa).

### Paso 8 — Aprobar solicitud (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Sesión Lynne → ID Governance → PIM → Approve requests → Solicitud de Joni.
- **En pantalla:** Confirma solicitante, rol y tiempo, selecciona Approve y consigna justificación. No uses Joni ni el administrador como aprobador sustituto.
- **Evidencia:** Solicitud aprobada por Lynne; verificar instancia activa aparte.
- [Documentación oficial: Aprobar solicitudes PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-approval-workflow).

### Paso 9 — Verificar privilegio activo (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Administrador → PIM → Microsoft Entra roles → Assignments → Active assignments.
- **En pantalla:** Busca Joni → Message Center Reader; constata Activated y fecha/hora de expiración aproximada 4 h. Corrobora con Eligible assignments.
- **Evidencia:** Active=1, Eligible=1 tras propagación.
- [Documentación oficial: Asignaciones PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-add-role-to-user).

### Paso 10 — Desactivar privilegio (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Sesión Joni → PIM → My roles → Active assignments → Deactivate.
- **En pantalla:** Tras el mínimo de tiempo indicado en el demo, desactiva la asignación temporal. No elimines la elegibilidad todavía.
- **Evidencia:** Privilegio activo retirado; elegibilidad permanece.
- [Documentación oficial: Activar y desactivar PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-activate-role).

### Paso 11 — Comprobar desactivación (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Administrador → PIM → Assignments → Active y Eligible.
- **En pantalla:** Confirma que Joni no aparece como Active pero todavía aparece como Eligible; espera propagación.
- **Evidencia:** Active=0, Eligible=1.
- [Documentación oficial: Asignaciones PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-add-role-to-user).

### Paso 12 — Retirar elegibilidad (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Administrador → PIM → Microsoft Entra roles → Assignments → Eligible assignments → Remove.
- **En pantalla:** Selecciona solo la elegibilidad de Joni en Message Center Reader creada en este ciclo y retírala. No elimines otras asignaciones.
- **Evidencia:** Elegibilidad de prueba retirada.
- [Documentación oficial: Asignaciones PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-add-role-to-user).

### Paso 13 — Verificar limpieza de roles (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → PIM → Assignments → Active assignments y Eligible assignments.
- **En pantalla:** Confirma filtros de rol y Joni, revisa solicitudes pendientes. No restaures configuración global si hay terceros o cambios concurrentes.
- **Evidencia:** Active=0, Eligible=0, sin pendientes de prueba.
- [Documentación oficial: Asignaciones PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-add-role-to-user).

### Paso 14 — Revisar restauración (Parcial)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → PIM → Settings → Message Center Reader; Conditional Access → Policies.
- **En pantalla:** Contrasta la configuración actual con el respaldo original y revisa la CA temporal exacta. El portal no valida automáticamente IDs del archivo de estado ni concurrencia; usa Restore sin Apply si seguiste PowerShell.
- **Evidencia:** Reglas y política temporal identificadas antes de cambiar.
- [Documentación oficial: Configuración de roles PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-change-default-settings).

### Paso 15 — Restaurar reglas y CA (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → PIM → Settings → Message Center Reader → Edit; Conditional Access → Política MFA temporal del solicitante.
- **En pantalla:** Restablece únicamente los valores originales registrados, retira exclusivamente la CA creada para este ciclo tras verificar ID y alcance. Si usaste el script, usa Restore -Apply para mantener estado coherente. Revisa consentimiento y método MFA aparte, sin retirar permisos preexistentes.
- **Evidencia:** Configuración vuelve a la línea base y CA temporal se retira; verificar lectura final.
- [Documentación oficial: Configuración de roles PIM](https://learn.microsoft.com/en-us/entra/id-governance/privileged-identity-management/pim-how-to-change-default-settings).
