# AB-650 · Demo 01.2 — Dominios, DNS y SPF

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
$tenant = "TU-TENANT.onmicrosoft.com"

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
