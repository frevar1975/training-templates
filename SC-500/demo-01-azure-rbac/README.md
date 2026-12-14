# DEMO 01 — Azure RBAC y mínimo privilegio con Azure CLI

SC-500 | Clase 1 | Después del slide 5 | 10 minutos en vivo

## Objetivo
Demostrar autenticación vs autorización, Reader vs Contributor vs Owner, alcance e herencia. Escenario Contoso: un desarrollador necesita consultar recursos sin modificarlos.

## Preparación (antes de clase)
Usar exclusivamente un grupo de recursos de laboratorio y un usuario sin roles elevados directos o heredados. Abrir Cloud Shell Bash como administrador y PowerShell local como desarrollador. El administrador necesita permisos de asignación RBAC. Completar MFA y cambio de contraseña antes de clase.

### Terminal A — administrador (Bash)
```bash
az account list -o table
az account set --subscription "<SUBSCRIPTION-ID>"
RG="rg-sc500-demo01"
SUB=$(az account show --query id -o tsv)
TENANT=$(az account show --query tenantId -o tsv)
USER="sc500-developer@<tenant>.onmicrosoft.com"
USER_ID=$(az ad user show --id "$USER" --query id -o tsv)
SCOPE="/subscriptions/$SUB/resourceGroups/$RG"
az group show -n "$RG" -o table
az storage account list -g "$RG" -o table
echo "Tenant: $TENANT | Subscription: $SUB | User: $USER_ID"
```
Si el grupo no existe: `az group create -n "$RG" -l eastus2`. Si falta un recurso de ejemplo, crear una cuenta StorageV2 Standard_LRS con nombre globalmente único y acceso público a blobs deshabilitado. Si falta el usuario, crearlo en Entra con contraseña temporal y sin roles administrativos.

```bash
az role assignment list --assignee "$USER_ID" --scope "$SCOPE" --include-inherited --include-groups --all -o table
az role assignment create --assignee-object-id "$USER_ID" --assignee-principal-type User --role Reader --scope "$SCOPE" -o table
```
Verificar que no exista Contributor, Owner u otro rol que permita escritura, incluyendo asignaciones a grupos. No retirar permisos ajenos al laboratorio.

### Terminal B — desarrollador (PowerShell)
```powershell
$env:AZURE_CONFIG_DIR="$HOME\.azure-sc500-developer"
az login --tenant "<TENANT-ID>" --use-device-code
az account set --subscription "<SUBSCRIPTION-ID>"
az account show --query user -o table
```
Si Conditional Access bloquea device code, usar az login --tenant con autenticación interactiva permitida.

## Ejecución en vivo

### 1. Reader: lectura permitida, escritura denegada (3 min)
Terminal B:
```powershell
az resource list -g rg-sc500-demo01 -o table
az group update -n rg-sc500-demo01 --set tags.SC500Demo=ReaderTest
```
Esperado: lista visible y AuthorizationFailed al modificar la etiqueta. Si la escritura funciona, detenerse y revisar roles efectivos.

### 2. Cambiar a Contributor (3 min)
Terminal A:
```bash
az role assignment create --assignee-object-id "$USER_ID" --assignee-principal-type User --role Contributor --scope "$SCOPE" -o table
az role assignment delete --assignee "$USER_ID" --role Reader --scope "$SCOPE"
az role assignment list --assignee "$USER_ID" --scope "$SCOPE" --include-inherited --include-groups --all -o table
```
Terminal B:
```powershell
az group update -n rg-sc500-demo01 --set tags.SC500Demo=ContributorTest
az group show -n rg-sc500-demo01 --query tags -o json
```
Esperado: etiqueta guardada. RBAC puede tardar varios minutos; renovar sesión si es necesario. Tener un segundo usuario Contributor preparado como respaldo.

### 3. Contributor no es Owner (2 min)
Mostrar los permisos de los roles desde Terminal A, sin intentar elevar privilegios:
```bash
az role definition list --name Contributor --query "[0].permissions" -o json
az role definition list --name Owner --query "[0].permissions" -o json
```
Contributor excluye la escritura de asignaciones de roles; Owner permite administrarlas. Mostrar IAM del grupo y la herencia al Storage Account. Management plane no equivale a acceso directo a datos mediante Entra; Contributor puede tener acceso a claves según el recurso.

### 4. Conexión con PIM (2 min)
¿Qué ocurre si el desarrollador solo necesita Contributor durante una hora, pero lo tiene permanentemente? Pasar al slide 6.

## Restablecer
Terminal A:
```bash
az role assignment delete --assignee "$USER_ID" --role Contributor --scope "$SCOPE"
az role assignment create --assignee-object-id "$USER_ID" --assignee-principal-type User --role Reader --scope "$SCOPE" -o table
az group update -n "$RG" --remove tags.SC500Demo
```
Usar una etiqueta reservada para la demo, sin sobrescribir etiquetas existentes. Conservar los recursos para repetir. No publicar credenciales ni tokens.

## Validación
- Reader: lectura sí, escritura no.
- Contributor: lectura y escritura sí, asignación de roles no.
- Scope: solo el grupo de laboratorio y sus recursos descendientes.
- Duración estimada: 10 minutos con ambiente preparado; propagación RBAC puede extenderla.
- Comandos pendientes de validación en el tenant del instructor.
