# SC-500 — DEMO 03: Conditional Access + What If

Clase 1, slide 15. Bolivia 22:00–22:10 / Perú 21:00–21:10.
Objetivo: evaluar la política existente sc500-require-mfa-portal sin activarla.
Requisitos: tenant de laboratorio, licencias CA adecuadas (P1; P2 para políticas basadas en riesgo), permisos de lectura de políticas y auditoría, usuario de prueba. Microsoft Graph puede requerir Policy.Read.All y AuditLog.Read.All y roles de directorio adecuados. No conceder permisos adicionales sin autorización.

## 1. Consultar política desde Cloud Shell Bash
```bash
az account show -o table
az ad signed-in-user show --query "{Name:displayName,UPN:userPrincipalName}" -o table
az rest --method GET --url "https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies" --query "value[].{Name:displayName,State:state,ID:id}" -o table
POLICY_NAME="sc500-require-mfa-portal"
POLICY_ID=$(az rest --method GET --url "https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies" --query "value[?displayName=='$POLICY_NAME'].id | [0]" -o tsv)
echo "$POLICY_ID"
```
Si el ID está vacío, detenerse y verificar tenant, permisos y nombre. Si hay paginación, revisar páginas adicionales. Confirmar que no haya políticas duplicadas con ese nombre.
```bash
az rest --method GET --url "https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies/$POLICY_ID" --query "{Name:displayName,State:state,Users:conditions.users,Applications:conditions.applications,Grant:grantControls}" -o json
```
Estados: enabledForReportingButNotEnforced = Report-only; enabled = On; disabled = Off.

## 2. What If en el portal
Abrir https://entra.microsoft.com > Protection > Conditional Access > What If.
- A: usuario incluido, recurso Microsoft Azure Management si está configurado, Windows, Browser. Revisar política aplicable y MFA.
- B: usuario excluido o fuera de alcance, si existe. Revisar por qué no aplica. No modificar política para forzar resultado.
- C: mismo usuario, otro recurso como Exchange Online. No aplica si solo protege Azure Management.
- D: comparar riesgo bajo/alto si la interfaz lo permite. El riesgo solo afecta el resultado si hay condiciones relevantes.
What If simula condiciones; no ejecuta MFA ni garantiza el resultado de un inicio de sesión real. Si la interfaz no muestra la política report-only, utilizar los registros de inicio de sesión como evidencia.

## 3. Auditoría
Iniciar sesión en Azure Portal con usuario de prueba en InPrivate. En Entra > Monitoring & health > Sign-in logs, seleccionar evento y revisar Conditional Access y Report-only.
```bash
az rest --method GET --url 'https://graph.microsoft.com/v1.0/auditLogs/signIns?$top=10' --query "value[].{Date:createdDateTime,User:userPrincipalName,App:appDisplayName,CA:conditionalAccessStatus}" -o table
az rest --method GET --url 'https://graph.microsoft.com/v1.0/auditLogs/signIns?$top=10' --query "value[].{User:userPrincipalName,App:appDisplayName,Policies:appliedConditionalAccessPolicies}" -o json
```
reportOnlySuccess: cumple; reportOnlyFailure: no cumple; reportOnlyInterrupted: acción adicional; reportOnlyNotApplied: fuera de alcance. Puede haber retrasos de ingestión. Preparar eventos de prueba previos. Si Graph devuelve 403 o no incluye políticas, usar portal y verificar permisos, sin elevar privilegios innecesariamente.

## 4. Cierre
No activar On ni modificar la política. No hay recursos nuevos ni limpieza necesaria.
Timing: 0–2 escenario y CLI; 2–7 What If; 7–9 auditoría; 9–10 conclusión.
Guía no probada en el tenant. Los resultados dependen de la configuración real y de otras políticas existentes.
