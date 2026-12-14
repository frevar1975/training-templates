import os
from flask import Flask, jsonify
from azure.identity import ManagedIdentityCredential
from azure.keyvault.secrets import SecretClient
from azure.core.exceptions import HttpResponseError

app = Flask(__name__)

@app.route("/")
def home():
    try:
        client = SecretClient(vault_url=os.environ["KEY_VAULT_URL"], credential=ManagedIdentityCredential())
        client.get_secret("demo-secret")
        return jsonify(status="SUCCESS", authentication="Managed Identity", message="Secret retrieved successfully")
    except HttpResponseError as error:
        return jsonify(status="DENIED" if error.status_code == 403 else "ERROR", azure_status=error.status_code), 403 if error.status_code == 403 else 500
    except Exception:
        return jsonify(status="ERROR", message="Authentication or configuration error"), 500
