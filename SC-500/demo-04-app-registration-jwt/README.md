# SC-500 — DEMO 04: App Registration y JWT

Clase 1, slide 16. Bolivia 22:15–22:25 / Perú 21:15–21:25. Preparar antes de clase.
Objetivo: distinguir autenticación, autorización, ID Token y Access Token.
Requisitos: Azure CLI Bash, Python 3, permisos para registrar aplicaciones y consentimiento delegado User.Read cuando corresponda. Device Code Flow debe estar permitido por las políticas del tenant. No desactivar controles para realizar la demo.

## 1. Registrar aplicación pública de laboratorio
```bash
az account show -o table
TENANT_ID=$(az account show --query tenantId -o tsv)
APP_NAME="sc500-demo04-jwt"
APP_ID=$(az ad app create --display-name "$APP_NAME" --sign-in-audience AzureADMyOrg --is-fallback-public-client true --query appId -o tsv)
az ad sp create --id "$APP_ID" --query "{Name:displayName,AppId:appId,ID:id}" -o table
az ad app show --id "$APP_ID" --query "{Name:displayName,ClientID:appId,ObjectID:id,Audience:signInAudience,PublicClient:isFallbackPublicClient}" -o json
```
Si el service principal ya existe, consultar con az ad sp show --id "$APP_ID". En Entra > App registrations > aplicación > API permissions, comprobar User.Read delegado de Microsoft Graph y consentimiento conforme a la política del tenant. No crear secretos.

## 2. Preparar Python
Desde el directorio de esta demo:
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
export TENANT_ID APP_ID
python demo_jwt.py
```
Abrir únicamente la URL indicada por la propia ejecución e introducir el código generado. Autenticarse con usuario de laboratorio. No compartir códigos ni tokens. Si el flujo está bloqueado, explicar el control y usar un ejemplo sintético.

## 3. Analizar el ID Token
El script decodifica localmente header y claims seleccionados, no imprime el token completo. Header: alg, typ, kid cuando estén presentes. Payload: iss (emisor), aud (cliente), tid (tenant), oid (objeto usuario), sub (sujeto), iat (emisión), nbf (inicio vigencia), exp (expiración). Signature: permite verificar autenticidad e integridad. Base64URL no es cifrado. Decodificar no valida firma ni vigencia.
ID Token acredita autenticación ante el cliente; Access Token autoriza acceso a una API según audiencia y permisos. scp representa permisos delegados y roles puede representar roles de aplicación. No usar ID Token para llamar a Graph. No depender del formato de tokens emitidos para APIs ajenas.
Validación real: firma con claves confiables, emisor, audiencia, vigencia y controles de autorización; usar bibliotecas apropiadas. Este script es didáctico, no un validador.

## 4. Limpieza
```bash
az ad app delete --id "$APP_ID"
```
Eliminar únicamente la aplicación de demo; verificar en Enterprise applications si quedan objetos asociados.

## 5. Timing
0–2 escenario y registro; 2–3 identificadores; 3–5 autenticación; 5–7 claims; 7–8 tipos de token; 8–9 validación; 9–10 cierre.
No se ha ejecutado en el tenant. Validar previamente permisos, consentimiento, flujo y entorno Python.
