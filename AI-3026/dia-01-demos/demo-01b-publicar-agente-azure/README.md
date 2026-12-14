# AI-3026 — Demo 01B: Publicar un agente Foundry en Azure App Service

Extensión del laboratorio 01. Instructor: 45–60 minutos después del laboratorio oficial; reservar tiempo adicional para aprovisionamiento. Objetivo: consumir el agente desde un navegador sin credenciales Azure del visitante. Demo controlada, no producción.

## 1. Preparar Foundry
En https://ai.azure.com crea o reutiliza un proyecto Foundry y despliega GPT-4.1-mini (según disponibilidad). En Agents crea it-support-agent, selecciona el modelo e indica: "You are Contoso's IT support assistant. Use available tools and do not invent policies." Añade File Search con IT_Policy.txt y Code Interpreter con system_performance.csv del laboratorio oficial. Guarda y prueba en Playground. Copia el Project endpoint (incluye /api/projects/<proyecto>). Usa únicamente datos ficticios.
Repositorio oficial: https://github.com/MicrosoftLearning/mslearn-ai-agents — Labfiles/01-build-agent-portal-and-vscode/Python.

## 2. Preparar Windows y VS Code
Instala Python 3.13, Azure CLI, Git, VS Code y extensión Azure App Service. En PowerShell:
```powershell
az login
az account list -o table
az account set --subscription "<subscription-id>"
mkdir ai3026-demo01b
cd ai3026-demo01b
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
mkdir webapp
cd webapp
mkdir templates
code .
```
Crea requirements.txt:
```text
azure-ai-projects==2.12.0
azure-identity==1.27.0
Flask==3.1.3
Flask-Limiter==4.1.1
gunicorn==27.0.1
openai==3.44.0
python-dotenv==1.2.4
```
Versiones observadas en la prueba del instructor; comprobar disponibilidad antes de clase. Instala:
```powershell
..\.venv\Scripts\python.exe -m pip install -r requirements.txt
$env:PROJECT_ENDPOINT = "https://<resource>.services.ai.azure.com/api/projects/<project>"
$env:AGENT_NAME = "it-support-agent"
```
La cuenta local necesita Foundry User en el proyecto. No guardar credenciales en el repositorio.

## 3. Crear agent.py
```python
import os
from functools import lru_cache
from dotenv import load_dotenv
from azure.ai.projects import AIProjectClient
from azure.identity import DefaultAzureCredential

load_dotenv()

@lru_cache(maxsize=1)
def get_client():
    project_client = AIProjectClient(
        endpoint=os.environ["PROJECT_ENDPOINT"],
        credential=DefaultAzureCredential()
    )
    return project_client.get_openai_client()

def create_conversation():
    return get_client().conversations.create(items=[]).id

def ask_agent(message, conversation_id):
    client = get_client()
    client.conversations.items.create(
        conversation_id=conversation_id,
        items=[{"type":"message","role":"user","content":message}]
    )
    response = client.responses.create(
        conversation=conversation_id,
        extra_body={"agent_reference":{
            "name":os.getenv("AGENT_NAME","it-support-agent"),
            "type":"agent_reference"
        }},
        input=""
    )
    return response.output_text
```
Explicar Lazy Initialization: importar el módulo no realiza consultas a Foundry; el cliente se crea al recibir una solicitud.
Prueba:
```powershell
..\.venv\Scripts\python.exe -c "from agent import ask_agent,create_conversation; print(ask_agent('Hello, what can you help me with?',create_conversation()))"
```

## 4. Crear app.py
```python
from flask import Flask, render_template, request, jsonify
from agent import ask_agent, create_conversation

app = Flask(__name__)
app.config["MAX_CONTENT_LENGTH"] = 8192

@app.route("/")
def home():
    return render_template("index.html")

@app.route("/chat", methods=["POST"])
def chat():
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({"error":"Mensaje invalido"}), 400
    message = data.get("message", "")
    if not isinstance(message, str):
        return jsonify({"error":"Mensaje invalido"}), 400
    message = message.strip()
    if not message or len(message) > 1000:
        return jsonify({"error":"Mensaje invalido"}), 400
    try:
        answer = ask_agent(message, create_conversation())
        return jsonify({"answer":answer})
    except Exception:
        app.logger.exception("Error en Foundry")
        return jsonify({"error":"Error consultando al agente"}), 500

if __name__ == "__main__":
    app.run(port=5000)
```
Cada petición crea una conversación nueva; no hay memoria entre mensajes. La validación de JSON y tamaño son mejoras propuestas respecto a la prueba original.

## 5. Crear templates/index.html
```html
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Contoso IT Support</title>
<style>
body{font:16px system-ui;background:#eef3f9;margin:0;padding:24px}
main{max-width:720px;margin:auto;background:white;padding:24px;border-radius:12px}
textarea{width:100%;box-sizing:border-box;padding:12px}
button{background:#0756a5;color:white;padding:12px;border:0;border-radius:6px}
#chat{white-space:pre-wrap;overflow-wrap:anywhere}
</style>
</head>
<body><main>
<h1>Contoso IT Support</h1>
<p>Asistente de soporte con Microsoft Foundry</p>
<div id="chat" aria-live="polite"></div>
<form id="form">
<label for="message">Tu consulta</label>
<textarea id="message" maxlength="1000" required></textarea>
<button id="send">Enviar</button>
</form>
<script>
const form=document.getElementById("form");
const chat=document.getElementById("chat");
const message=document.getElementById("message");
const send=document.getElementById("send");
function add(text){
  const p=document.createElement("p");
  p.textContent=text;
  chat.appendChild(p);
}
form.addEventListener("submit",async e=>{
  e.preventDefault();
  const value=message.value.trim();
  if(!value)return;
  send.disabled=true;
  add("Tu: "+value);
  message.value="";
  try{
    const r=await fetch("/chat",{method:"POST",
      headers:{"Content-Type":"application/json"},
      body:JSON.stringify({message:value})});
    const data=await r.json();
    add("Agente: "+(r.ok?data.answer:data.error));
  }catch{add("Error de conexion");}
  finally{send.disabled=false;}
});
</script></main></body></html>
```
Interfaz reconstruida equivalente a la probada; no copia literal del HTML original.
Ejecuta:
```powershell
..\.venv\Scripts\python.exe app.py
```
Abre http://127.0.0.1:5000 y pregunta al agente. Ctrl+C para detener.

## 6. Preparar despliegue
Crea .deployment:
```ini
[config]
SCM_DO_BUILD_DURING_DEPLOYMENT=true
```
La carpeta webapp debe contener exclusivamente app.py, agent.py, requirements.txt, .deployment y templates/index.html. No publicar .env, .venv, logs ni archivos ZIP de diagnóstico.

## 7. Crear Azure App Service
En https://portal.azure.com: Create a resource > Web App. Selecciona suscripción, grupo de recursos de demo, nombre único, Publish: Code, Runtime: Python 3.13, OS: Linux, región disponible (West US 3 en la prueba), plan B1 sugerido (coste). Review + create.
En Networking > Access restrictions permite solo IPs autorizadas durante la demo; deniega las demás. HTTPS Only habilitado. No habilitar login del visitante para esta prueba controlada.

## 8. Variables y autenticación
En App Service > Settings > Environment variables > App settings añade PROJECT_ENDPOINT (endpoint real), AGENT_NAME (it-support-agent), SCM_DO_BUILD_DURING_DEPLOYMENT (true). Apply.
En Identity > System assigned > On > Save.
En el recurso del proyecto Foundry > Access control (IAM) > Add role assignment > Foundry User > Managed identity > App Service > selecciona la aplicación > Review + assign. Usa el ámbito del proyecto cuando esté disponible. Espera propagación. No confundir Azure AI Developer con Foundry User. No se necesita API key.

## 9. Startup y publicación
App Service > Configuration > Stack settings > Startup Command:
```bash
gunicorn --bind=0.0.0.0:8000 --workers 1 --threads 4 --timeout 180 app:app
```
Guardar. En VS Code abre solo webapp, inicia sesión en la extensión Azure, selecciona directorio y suscripción correctos. Azure > App Service > clic derecho en la aplicación existente > Deploy to Web App > confirma carpeta webapp. Espera compilación y arranque. Start si está detenido. Abre el dominio HTTPS desde Overview.

## 10. Validar
Pregunta "Hello, what can you help me with?" y comprueba respuesta. Luego "What is the company password policy?" y "Analyze system_performance.csv and summarize CPU usage." Contrasta con los archivos y Playground; no aceptar respuestas inventadas. File Search y Code Interpreter no quedaron confirmados en la prueba inicial. Abrir ventana privada desde IP autorizada para demostrar que el visitante no necesita cuenta Azure.

## 11. Resolver 503
App Service logs > Application logging (Filesystem) > Log stream. Revisar Traceback y errores de Gunicorn. En la prueba se observó ModuleNotFoundError: No module named 'app', exit code 3 y bloqueo temporal por reinicios. Verificar carpeta de despliegue, compilación y startup. Oryx puede almacenar output.tar.zst en wwwroot y extraer a /tmp. En SSH del App Service:
```bash
pwd
ls -la /home/site/wwwroot
find . -maxdepth 3 -name "app.py"
python -c "from app import app; print('FLASK OK')"
curl -I http://127.0.0.1:8000/
```
Esperado: ./app.py, FLASK OK, HTTP/1.1 200 OK. Si SSH no abre, revisar logs de despliegue. No ejecutar ./app.py como Bash. Los comandos SSH son diagnósticos, no reparaciones. El redespliegue y arranque posterior funcionaron; no se demostró causa raíz exacta. Si HTTP 200 pero chat falla, revisar endpoint, nombre, identidad, rol y red.

## 12. Cierre y seguridad
Explicar navegador -> Flask/Gunicorn -> Managed Identity -> Foundry -> agente/herramientas. La identidad autentica al servidor, no al visitante. Antes de acceso anónimo general implementar límites de peticiones y concurrencia, cuotas globales, protección de abuso, monitoreo y alertas de coste (no son un límite duro), política de retención y eliminación de conversaciones. Flask-Limiter instalado no significa activado. Mantener restricciones de IP hasta implementar y validar controles. Detener la app al terminar; eliminar recursos exclusivos de demo cuando ya no se necesiten (detener app no elimina coste del plan). No borrar el proyecto del laboratorio compartido.

## Timing sugerido
0–5 arquitectura; 5–15 preparación y SDK; 15–25 Flask y HTML; 25–40 App Service, identidad y despliegue; 40–50 pruebas; 50–60 seguridad y diagnóstico. Aprovisionamiento puede extenderlo.
