# AB-650 · Lab 1 · Template E5

Práctica reutilizable para establecer la configuración base, comprobar la asignación de licencias por grupos y diagnosticar problemas de servicio. Duración guiada: 40 minutos.

## Tu misión

El lunes ingresan dos personas al piloto de Microsoft 365. Antes de habilitarles el acceso, tenés que comprobar que el tenant está listo. Luego llega un reporte de fallas en Teams y un pedido de recuperar un archivo de Finanzas.

| Bloque | Tiempo | Lo que vas a demostrar |
|---|---|---|
| Configuración base | 10 min | Identificás quién recibe avisos técnicos y diagnosticás el correo saliente. |
| Licencias | 15 min | Explicás quién recibe E5 y comprobás la corrección. |
| Operación y recuperación | 15 min | Fundamentás qué investigar y cómo recuperar un archivo. |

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

**Problema.** El dominio está verificado y recibe correo, pero los mensajes salientes fallan SPF. ¿Cuál de los tres registros revisarías?

**Probalo.** Primero comprobá la configuración del tenant. Después resolvé el caso DNS.

- **4 min:** Microsoft 365 admin center → Settings → Org settings → Organization profile → Organization information. Configurá el contacto técnico y volvé a abrir el panel. Mostrá la dirección de facturación. Para un tenant propio, conservá los datos reales.
- **3 min:** Organization profile → Custom themes → Default theme → Colors. Aplicá el color de prueba y verificá el contraste. En Org settings → Services → Reports, comprobá que se ocultan los nombres.
- **3 min:** Caso DNS. Entregá un TXT de verificación, un MX y un TXT SPF con `v=spf1 -all`. Pedí que identifiquen el propósito y propongan la corrección según los emisores autorizados. Usá registros ficticios.

## 2. Licencias por grupo · 15 min

**Problema.** Una persona pertenece directamente al grupo que va a recibir E5. La otra pertenece al grupo hijo. Antes de asignar, anotá quién esperás que reciba E5 y por qué.

**Predicción:** ________________________________________________

**Probalo.** Creá dos usuarios sin licencia en Users → Active users. En Microsoft Entra → Groups → All groups, creá dos grupos de seguridad con membresía asignada. Poné al usuario A directamente en el grupo padre. Poné al usuario B en el grupo hijo y agregá ese grupo al padre.

En Billing → Licenses, asigná E5 al padre. Esperá el procesamiento y registrá el estado. Luego asigná E5 al hijo. En Users → Active users → usuario B → Licenses and apps → Apps, documentá los planes que muestre el SKU.

| Fase | Usuario A | Usuario B | Puestos E5 usados |
|---|---|---|---|
| Base | | | |
| E5 en el padre | | | |
| E5 en ambos grupos | | | |

## 3. Salud, conectividad y recuperación · 15 min

**Problema.** Dos usuarios reportan fallas en Teams. Además, Finanzas necesita recuperar un archivo sobrescrito sin revertir los cambios del resto del sitio.

**Decidí con evidencia.** Compará qué informa Microsoft con lo que observan los clientes. Para la restauración, justificá el alcance y el destino.

- **4 min:** Health → Service health. Registrá el ID, la hora y el servicio de un aviso o incidente si hay uno. Configurá la notificación de correo y confirmá que se guardó.
- **5 min en clase:** compará dos reportes preparados antes de clase en Health → Network connectivity. Registrá red de salida, front door de Exchange, HTTPS y WSS para Copilot, pérdida UDP de Teams y enlaces señalados. Relacioná resultados con Service Health y marcá cualquier dato simulado.
- **2 min:** Settings → Microsoft 365 Backup → Go to Pay-as-you-go. Registrá el requisito de facturación y permisos de Azure. Inspección únicamente.
- **4 min:** caso de un archivo sobrescrito. Primero evaluá el historial de versiones. Si se requiere Backup, definí punto, alcance, destino alternativo, responsables y criterio de aceptación.

## Evidencia para entregar

- [ ] Mostré dónde se confirma el contacto técnico, qué tema quedó aplicado y cómo se ocultan los nombres en los informes.
- [ ] Identifiqué el registro SPF y expliqué la corrección propuesta.
- [ ] Completé la tabla de licencias y expliqué qué cambio resolvió el caso del usuario B.
- [ ] Registré qué evidencia respalda mi hipótesis sobre Teams y qué prueba haría después.
- [ ] Escribí qué recuperaría, dónde lo validaría y quién daría la aprobación.

**Salida en un minuto.** Explicá a otro administrador qué cambiaste, cómo lo comprobaste y qué dato todavía te falta.
