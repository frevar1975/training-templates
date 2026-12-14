# SC-500 — DEMO 02: Managed Identity + Key Vault

Clase 1, slide 10. Duración en vivo: 10 minutos. Preparar antes de clase.
Objetivo: demostrar autenticación sin secretos y autorización mediante RBAC.
Requisitos: Azure CLI Bash, suscripción de laboratorio, permisos para crear recursos y asignar roles, Python 3.12 disponible en App Service. B1 tiene costo. No utilizar secretos reales.

## 1. Variables y recursos
Ejecutar desde el directorio que contiene app.py y requirements.txt.
```bash
az account show -o table
RG="rg-sc500-demo02"
LOCATION="eastus2"
SUFFIX=$(date +%s)
PLAN="asp-sc500-demo02"
APP="app-sc500-demo02-$SUFFIX"
KV="kv-sc500-$SUFFIX"
ADMIN_ID=$(az ad signed-in-user show --query id -o tsv)
az group create -n "$RG" -l "$LOCATION"
az keyvault create -n "$KV" -g "$RG" -l "$LOCATION" --enable-rbac-authorization true
KV_ID=$(az keyvault show -n "$KV" -g "$RG" --query id -o tsv)
az role assignment create --assignee-object-id "$ADMIN_ID" --assignee-principal-type User --role "Key Vault Secrets Officer" --scope "$KV_ID"
```
Esperar propagación antes de crear el secreto.
```bash
az keyvault secret set --vault-name "$KV" --name demo-secret --value Contoso-SC500-Demo --query id -o tsv
az appservice plan create -n "$PLAN" -g "$RG" -l "$LOCATION" --is-linux --sku B1
az webapp list-runtimes --os linux -o table
az webapp create -n "$APP" -g "$RG" --plan "$PLAN" --runtime "PYTHON:3.12"
az webapp identity assign -n "$APP" -g "$RG"
MI_ID=$(az webapp identity show -n "$APP" -g "$RG" --query principalId -o tsv)
```

## 2. Desplegar aplicación
Los archivos app.py y requirements.txt están incluidos. La aplicación utiliza ManagedIdentityCredential explícitamente y nunca devuelve el secreto.
```bash
az webapp config appsettings set -n "$APP" -g "$RG" --settings KEY_VAULT_URL="https://$KV.vault.azure.net/" SCM_DO_BUILD_DURING_DEPLOYMENT=true -o none
az webapp config set -n "$APP" -g "$RG" --startup-file "gunicorn --bind=0.0.0.0:8000 app:app" -o none
zip -j deploy.zip app.py requirements.txt
az webapp deploy -n "$APP" -g "$RG" --src-path deploy.zip --type zip
HOST=$(az webapp show -n "$APP" -g "$RG" --query defaultHostName -o tsv)
URL="https://$HOST"
echo "$URL"
```
Esperar arranque. Mantener la sesión Bash para conservar variables. Si hay error 500, revisar logs y configuración antes de la clase.

## 3. En vivo: acceso denegado
```bash
curl -i "$URL"
```
Esperado HTTP 403, status DENIED. La identidad existe pero no tiene autorización. Verificar que no tenga roles heredados que concedan acceso y que la red del vault permita la conexión.

## 4. En vivo: mínimo privilegio
```bash
az role assignment create --assignee-object-id "$MI_ID" --assignee-principal-type ServicePrincipal --role "Key Vault Secrets User" --scope "$KV_ID"
az role assignment list --scope "$KV_ID" --query "[?principalId=='$MI_ID'].{Role:roleDefinitionName,Principal:principalId}" -o table
curl -i "$URL"
```
Esperado HTTP 200, status SUCCESS. Esperar propagación RBAC; puede superar el tiempo de clase. Preparar una segunda aplicación autorizada como respaldo. Secrets User lee secretos, Secrets Officer administra secretos, ninguno concede roles RBAC. Managed Identity autentica; RBAC autoriza.

## 5. Restablecer
```bash
az role assignment delete --assignee "$MI_ID" --role "Key Vault Secrets User" --scope "$KV_ID"
```
Esperar propagación y verificar 403. Para eliminar el entorno dedicado (destructivo):
```bash
az group delete -n "$RG" --yes --no-wait
```
Key Vault puede permanecer en soft delete. No purgar automáticamente.

## 6. Timing
0–2 problema y arquitectura; 2–4 código e identidad; 4–5 acceso denegado; 5–6 asignar rol; 6–8 verificar; 8–10 explicar y concluir.

## 7. Validación
Guía propuesta, no ejecutada en el tenant. Revisar políticas de Azure, permisos, disponibilidad regional y propagación antes de impartir. Endpoint de demostración público: solo devuelve estado, no secretos; eliminar al finalizar.
