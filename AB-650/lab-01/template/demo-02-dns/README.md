# AB-650 · Demo 01.2 — Dominios, DNS y SPF

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-01\template\demo-02-dns`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-DnsSpfDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Resolve-DnsName es necesario solo para inspeccionar. La simulación no requiere Graph; conserva $dnsDemo, $spfDemo y la función en la misma ventana.


Plantilla maestra reutilizable.

## Objetivo

Distinguir registros DNS de verificación y servicio; observar MX y SPF de un dominio autorizado y demostrar un fallo SPF con datos ficticios. Preparar, detectar, remediar, validar y reiniciar sin modificar ningún registro DNS real.

## Requisitos

- Windows PowerShell 5.1 y Resolve-DnsName (incluido en Windows). La simulación no necesita Microsoft Graph, permisos de administrador ni conexión a un tenant.
- Para Inspect: conectividad DNS y el nombre de un dominio autorizado. No se necesita consentimiento Graph.
- Abre PowerShell en esta carpeta. No ingreses credenciales ni publiques datos de tu entorno.

## Abrir la guía

```powershell
Start-Process .\index.html
```

También puedes acceder desde el index central del curso. El campo de tenant personaliza los comandos.

## Consultar DNS real (solo lectura)

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }

.\scripts\Invoke-DnsSpfDemo.ps1 -TenantDomain $tenant -Stage Inspect
```

Inspect consulta MX y exclusivamente los TXT que comienzan con SPF. Los demás TXT no se muestran. Un fallo de resolución, un vacío de resultados o un problema de conectividad no prueban que el dominio carezca de SPF. El script no determina cumplimiento del DNS real, porque desconoce los remitentes autorizados por tu organización.

## Simular y repetir

```powershell
.\scripts\Invoke-DnsSpfDemo.ps1 -TenantDomain $tenant -Stage Simulate
```

El script crea objetos locales para un dominio ficticio reservado (.example), no registros en un servidor DNS. Cada ejecución empieza de cero y termina reiniciando el escenario.

| Etapa | SPF ficticio | Resultado esperado |
|---|---|---|
| Preparar y detectar | v=spf1 -all | NO CONFORME |
| Remediar y validar | v=spf1 include:spf.protection.outlook.com -all | CONFORME |
| Reiniciar | v=spf1 -all | NO CONFORME |

La política ficticia permite únicamente Microsoft 365 como origen de correo. La comparación exacta del TXT no sustituye un validador del protocolo: no evalúa expansión de includes, sintaxis completa, límites de consultas, mecanismo de alineación ni remitentes legítimos adicionales. Nunca sobrescribas el SPF de una organización real con el valor de ejemplo sin inventariar todos sus emisores y autorizar el cambio. Un fallo SPF no implica rechazo universal de mensajes; la decisión corresponde al receptor.

La página HTML también ofrece los pasos manuales para demostrar cada etapa, con botones de copia, configuración de dominio y checklist.

## Conceptos para la clase

- TXT MS=...: demuestra control del dominio.
- MX: destino para correo entrante.
- TXT SPF: identifica orígenes de correo autorizados para el dominio evaluado.
- Autodiscover: ayuda a los clientes a localizar la configuración de buzón.
- SPF y MX son diferentes; un MX correcto no asegura que el correo saliente supere SPF.
- No se modifica el DNS del dominio inicial onmicrosoft.com.

## Solución de problemas

- Resolve-DnsName no encontrado: ejecuta desde Windows con el módulo DnsClient disponible.
- Error de resolución: valida el dominio y la conectividad DNS; usa la simulación local mientras tanto.
- En la simulación, si faltan los objetos después de cerrar PowerShell, repite el paso de preparación o usa Simulate.
- El script integrado debe probarse en el entorno de destino; el escenario utiliza únicamente datos ficticios.

## Documentación oficial

- [Lab 1: Operate the Microsoft 365 tenant](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/01-operate-microsoft-365-tenant.html)
- [Configurar SPF para Microsoft 365](https://learn.microsoft.com/es-es/defender-office-365/email-authentication-spf-configure)
- [Registros DNS externos para Microsoft 365](https://learn.microsoft.com/microsoft-365/enterprise/external-domain-name-system-records)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Consultar DNS (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración → Dominios → Dominio autorizado → Registros DNS.
- **En pantalla:** Mira los registros esperados y compara con los actuales o la comprobación de estado. La resolución DNS desde el equipo es la obtenida con Resolve-DnsName.
- **Evidencia:** MX y SPF esperados; distingue configuración de resolución efectiva.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).

### Paso 2 — Preparar caso simulado (Simulación)

- **Ruta:** Explorador / simulador local → Página del demo → Diagrama MX/SPF → Caso ficticio.
- **En pantalla:** Muestra la tabla ficticia de registros, incluyendo SPF v=spf1 -all. No añadas registros al proveedor DNS ni a un dominio real.
- **Evidencia:** Caso de fallo preparado solo en la explicación.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).

### Paso 3 — Detectar SPF restrictivo (Simulación)

- **Ruta:** Explorador / simulador local → Página del demo → Caso ficticio → TXT SPF.
- **En pantalla:** Localiza el único registro TXT SPF ficticio y explica qué emisores autoriza. No cambies la zona real.
- **Evidencia:** Ningún emisor autorizado por el ejemplo.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).

### Paso 4 — Evaluar política (Simulación)

- **Ruta:** Explorador / simulador local → Página del demo → Política esperada → Comparar.
- **En pantalla:** Compara el TXT ficticio con la política esperada para Microsoft 365; el script automatiza la evaluación.
- **Evidencia:** Resultado no conforme en el caso inicial.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).

### Paso 5 — Remediar en el modelo (Simulación)

- **Ruta:** Explorador / simulador local → Página del demo → SPF propuesto → Comparar antes/después.
- **En pantalla:** Presenta la cadena de ejemplo del script como alternativa del modelo. No la publiques en DNS: producción necesita inventario de remitentes y validación.
- **Evidencia:** La simulación cambia a conforme; DNS real intacto.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).

### Paso 6 — Repetir sin cambios DNS (Simulación)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración → Dominios → Registros DNS.
- **En pantalla:** Reabre la lista real únicamente para lectura y vuelve al caso ficticio inicial para repetir la explicación.
- **Evidencia:** Sin modificación de registros ni verificación forzada.
- [Documentación oficial: Registros DNS](https://learn.microsoft.com/microsoft-365/admin/get-help-with-domains/information-for-dns-records).
