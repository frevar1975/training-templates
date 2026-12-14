import os
import json
import base64
from datetime import datetime, timezone
import msal

app = msal.PublicClientApplication(os.environ["APP_ID"], authority="https://login.microsoftonline.com/" + os.environ["TENANT_ID"])
flow = app.initiate_device_flow(scopes=["User.Read"])
if "user_code" not in flow:
    raise RuntimeError("No se pudo iniciar Device Code Flow")
print(flow["message"])
result = app.acquire_token_by_device_flow(flow)
if "id_token" not in result:
    print(result.get("error"), result.get("error_description"))
    raise SystemExit(1)
def decode(segment):
    return json.loads(base64.urlsafe_b64decode(segment + "=" * (-len(segment) % 4)))
header, payload, signature = result["id_token"].split(".")
print("HEADER:", json.dumps(decode(header), indent=2))
claims = decode(payload)
for key in ["iss", "aud", "tid", "oid", "sub", "ver", "iat", "nbf", "exp"]:
    if key in claims:
        print(f"{key}: {claims[key]}")
print("Expiration UTC:", datetime.fromtimestamp(claims["exp"], timezone.utc))
print("Decodificar no equivale a validar. No se muestra el token completo.")
