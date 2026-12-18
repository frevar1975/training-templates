# AB-650 · Demo 01.1 — Configuración organizacional

Plantilla maestra reutilizable.

## Objetivo

Identificar la configuración de la organización, distinguir dominios inicial y predeterminado y comprobar la privacidad de los informes respecto de una política ficticia. Practicar un escenario de incumplimiento y remediación sin modificar datos ni configuración en el tenant.

## Prerrequisitos

- Tenant de laboratorio autorizado, identidad con las funciones de lectura necesarias. Comprueba que tu suscripción permite el uso previsto.
- Windows PowerShell 5.1 y módulos Microsoft.Graph.Authentication y Microsoft.Graph.Identity.DirectoryManagement.
- Para Inspect: consentimiento delegado Organization.Read.All y ReportSettings.Read.All; el usuario debe estar autorizado para consultar estos datos. Simulate no necesita conexión ni consentimientos.
- Abre PowerShell dentro de la carpeta de esta demo. No publiques resultados, dominios, identificadores ni credenciales.

## Abrir la interfaz

```powershell
Start-Process .\index.html
```

Puedes abrirla también desde el index central del curso. Introduce el dominio de Microsoft 365 una sola vez; se aplicará a los comandos sin modificar el repositorio.

## Ejecutar el diagnóstico

```powershell
$tenant = "TU-TENANT.onmicrosoft.com"

Get-Module -ListAvailable -Name Microsoft.Graph.Authentication,Microsoft.Graph.Identity.DirectoryManagement |
    Select-Object Name,Version

# Instalar solo si hace falta:
# Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
# Install-Module Microsoft.Graph.Identity.DirectoryManagement -Scope CurrentUser

.\scripts\Invoke-OrganizationBaseline.ps1 -TenantDomain $tenant -Stage Inspect
```

El resultado incluye nombre organizativo, país e idioma, lista de dominios verificados y la propiedad displayConcealedNames. La consulta comprueba que el tenant coincide con el dominio de trabajo. No exporta los resultados ni cambia ajustes.

## Simular y repetir

```powershell
.\scripts\Invoke-OrganizationBaseline.ps1 -TenantDomain $tenant -Stage Simulate
```

| Escenario | Valor | Evaluación respecto de la política ficticia |
|---|---|---|
| Incumplimiento simulado | False | NO CONFORME |
| Remediación simulada | True | CONFORME |

Los resultados son simulados; no se ha realizado un cambio de configuración. Para la clase siguiente, vuelve a ejecutar Inspect y Simulate. No es necesario restablecer el tenant.

## Interpretación y verificación visual

- displayConcealedNames=True oculta datos identificables en informes de uso; False permite que aparezcan. No es una medida universal de cumplimiento: depende de la política de la organización.
- País, idioma y nombre son inventario; no se evalúan como fallos de seguridad.
- En Microsoft 365 Admin Center: Settings > Org settings > Services > Reports. Revisa el ajuste de privacidad; no guardes cambios para repetir la demo.
- Si el cmdlet devuelve 403, verifica los permisos de lectura y la identidad conectada. No concedas permisos de escritura por una consulta.
- Si la autenticación se cancela, repite el inicio de sesión.
- Si if / elseif / else se ejecutan separados en PowerShell interactivo, copia todo el bloque como una instrucción o utiliza el script integrado.

## Alcance y metodología

Adaptación del primer ejercicio del Lab 1 para un tenant de práctica E5. El laboratorio oficial puede emplear E7 y contempla cambios globales de perfil, dirección y tema de la organización; aquí esos cambios no se realizan. El objetivo es demostrar inventario y privacidad con operaciones de lectura y casos ficticios. El script empaquetado debe verificarse en el entorno de destino.

## Documentación oficial

- [Lab 1: Operate the Microsoft 365 tenant](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/01-operate-microsoft-365-tenant.html)
- [Microsoft Graph: obtener la configuración de informes](https://learn.microsoft.com/en-us/graph/api/adminreportsettings-get)
- [Microsoft Graph: propiedad displayConcealedNames](https://learn.microsoft.com/en-us/graph/api/resources/adminreportsettings)
