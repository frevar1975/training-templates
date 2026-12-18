# AB-650 · Centro de demos

Plantilla maestra.

## Iniciar el panel

Clona o actualiza el repositorio, abre esta carpeta en PowerShell y ejecuta:

```powershell
Start-Process .\index.html
```

En el panel, introduce el dominio de Microsoft 365 y selecciona **Aplicar tenant**. El valor se traslada a los comandos de todos los demos mediante la navegación local; cuando el navegador lo admite, se conserva en su almacenamiento local. No ingreses contraseñas ni publiques dominios reales en el repositorio.

El índice central permite seleccionar los demos disponibles y abrirlos dentro del mismo panel. No requiere servidor local; para ejecutar comandos de Microsoft Graph o Exchange Online necesitas conectividad y un entorno autorizado de práctica.

## Demos del Lab 0

| Demo | Estado | Acceso |
|---|---|---|
| 00.1 Diagnóstico y licencias | Disponible | [Guía y scripts](lab-00/template/demo-01-licencias/README.md) |
| 00.2 Usuarios y grupos | Disponible | [Guía y scripts](lab-00/template/demo-02-identidades/README.md) |
| 00.3 Roles administrativos | Disponible | [Guía y scripts](lab-00/template/demo-03-roles/README.md) |
| 00.4 SharePoint Online | Disponible | [Guía y scripts](lab-00/template/demo-04-sharepoint/README.md) |
| 00.5 Auditoría con Purview | Disponible (evidencia sujeta a ingesta) | [Guía y scripts](lab-00/template/demo-05-auditoria/README.md) |

## Demos del Lab 1

| Demo | Estado | Acceso |
|---|---|---|
| 01.1 Configuración organizacional | Disponible (lectura y simulación) | [Guía y scripts](lab-01/template/demo-01-configuracion/README.md) |
| 01.2 Dominios y DNS | Disponible (lectura y simulación) | [Guía y scripts](lab-01/template/demo-02-dns/README.md) |
| 01.3 Licencias por grupos | Disponible (escenario dedicado y reversible) | [Guía y scripts](lab-01/template/demo-03-licencias-grupos/README.md) |
| 01.4 Service Health y conectividad | Disponible (lectura y simulación) | [Guía y scripts](lab-01/template/demo-04-service-health/README.md) |
| 01.5 Backup y recuperación | Disponible (inspección y simulación local) | [Guía y scripts](lab-01/template/demo-05-backup/README.md) |

## Demos del Lab 2

| Demo | Estado | Acceso |
|---|---|---|
| 02.1 Buzones compartidos | Disponible (configuración y apertura verificadas; entrega pendiente de confirmación) | [Guía y scripts](lab-02/template/demo-01-buzones/README.md) |
| 02.2 Teams y canales privados | Disponible (membresía y sitio confirmados) | [Guía y scripts](lab-02/template/demo-02-teams/README.md) |
| 02.3 Copilot en reuniones | Disponible (configuración y retirada verificadas; uso de IA no probado) | [Guía y scripts](lab-02/template/demo-03-copilot/README.md) |
| 02.4 SharePoint y permisos excesivos | Disponible (configuración, acceso a biblioteca y remediación verificados; denegación visual posterior pendiente) | [Guía y scripts](lab-02/template/demo-04-sharepoint-permisos/README.md) |
| 02.5 Descubrimiento de Copilot | Disponible (consultas de solo lectura y simulación; no activa RCD) | [Guía y scripts](lab-02/template/demo-05-rcd/README.md) |

## Demos del Lab 3

| Demo | Estado | Acceso |
|---|---|---|
| 03.1 Alta masiva de identidades | Disponible; operaciones base verificadas | [Guía y scripts](lab-03/template/demo-01-onboarding/README.md) |
| 03.2 Grupos de seguridad y errores | Disponible; operaciones base verificadas | [Guía y scripts](lab-03/template/demo-02-grupos-errores/README.md) |
| 03.3 Contactos externos e invitados B2B | Híbrido; invitación no confirmada | [Guía y scripts](lab-03/template/demo-03-contactos-b2b/README.md) |
| 03.4 Unidades administrativas y Helpdesk | Disponible; alcance, prueba y reinicio verificados | [Guía y scripts](lab-03/template/demo-04-unidades-administrativas/README.md) |
| 03.5 PIM y acceso temporal | Disponible; ciclo real validado, restauración pendiente de prueba | [Guía y scripts](lab-03/template/demo-05-pim/README.md) |

Los nuevos demos se incorporarán al panel conforme estén preparados. Las páginas individuales se mantienen para que sean reutilizables. No publiques información del tenant, cuentas reales ni credenciales.
