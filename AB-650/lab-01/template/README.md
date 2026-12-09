# AB-650 · Lab 1 · Template E5

Práctica reutilizable para establecer la configuración base, comprobar la asignación de licencias por grupos y diagnosticar problemas de servicio. Duración guiada: 40 minutos.

## Preparación

| Dato del entorno | Completar antes de clase |
|---|---|
| Dominio del tenant de práctica | |
| Nombre exacto del SKU E5 y puestos libres | |
| Cuenta de contacto técnico de prueba | |
| Dos usuarios de prueba sin licencia | |
| Dos clientes y sus redes de salida | |

Prepará dos puestos E5 y una cuenta con permisos para las tareas administrativas. Si la capacidad está ocupada, identificá únicamente cuentas de prueba autorizadas para liberar puestos. Si no hay capacidad, usá la tabla como caso guiado. Conservá los objetos para el Lab 2.

## 1. Configuración base · 10 min

- **4 min:** Microsoft 365 admin center → Settings → Org settings → Organization profile → Organization information. Configurá el contacto técnico y volvé a abrir el panel. Mostrá la dirección de facturación. Para un tenant propio, conservá los datos reales.
- **3 min:** Organization profile → Custom themes → Default theme → Colors. Aplicá el color de prueba y verificá el contraste. En Org settings → Services → Reports, comprobá que se ocultan los nombres.
- **3 min:** Caso DNS. Entregá un TXT de verificación, un MX y un TXT SPF con `v=spf1 -all`. Pedí que identifiquen el propósito y propongan la corrección según los emisores autorizados. Usá registros ficticios.

## 2. Licencias por grupo · 15 min

Creá dos usuarios sin licencia en Users → Active users. En Microsoft Entra → Groups → All groups, creá dos grupos de seguridad con membresía asignada. Poné al usuario A directamente en el grupo padre. Poné al usuario B en el grupo hijo y agregá ese grupo al padre.

En Billing → Licenses, asigná E5 al padre. Esperá el procesamiento y registrá el estado. Luego asigná E5 al hijo. En Users → Active users → usuario B → Licenses and apps → Apps, documentá los planes que muestre el SKU.

| Fase | Usuario A | Usuario B | Puestos E5 usados |
|---|---|---|---|
| Base | | | |
| E5 en el padre | | | |
| E5 en ambos grupos | | | |

## 3. Salud, conectividad y recuperación · 15 min

- **4 min:** Health → Service health. Registrá el ID, la hora y el servicio de un aviso o incidente si hay uno. Configurá la notificación de correo y confirmá que se guardó.
- **5 min en clase:** compará dos reportes preparados antes de clase en Health → Network connectivity. Registrá red de salida, front door de Exchange, HTTPS y WSS para Copilot, pérdida UDP de Teams y enlaces señalados. Relacioná resultados con Service Health y marcá cualquier dato simulado.
- **2 min:** Settings → Microsoft 365 Backup → Go to Pay-as-you-go. Registrá el requisito de facturación y permisos de Azure. Inspección únicamente.
- **4 min:** caso de un archivo sobrescrito. Primero evaluá el historial de versiones. Si se requiere Backup, definí punto, alcance, destino alternativo, responsables y criterio de aceptación.

## Evidencia para entregar

Contacto técnico verificado, configuración de informes, diagnóstico SPF, tabla de licencias, comparación de conectividad, requisito de Backup y decisión de restauración.
