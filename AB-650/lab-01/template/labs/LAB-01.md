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

> ¿Cómo comprobás que el tenant quedó configurado y detectás la causa del fallo SPF?

### 1.1 · Perfil de la organización · 4 min

**Dónde:** Microsoft 365 admin center → Show all → Settings → Org settings → Organization profile → Organization information

1. En **Technical contact**, ingresá el correo de administración de la práctica.
2. Pulsá **Save**.
3. Volvé a abrir **Organization information** y comprobá el correo.
4. Pulsá **Edit address** para abrir **Billing accounts**.
5. Seleccioná la cuenta de facturación y ubicá **Sold to address**.

Consultá la dirección de facturación en el tenant de práctica. Conservá los datos reales en un tenant propio.

**Verificación:** El correo del contacto técnico coincide con el valor que guardaste.

### 1.2 · Tema e informes · 3 min

**Dónde:** Org settings → Organization profile → Custom themes → Default theme → Colors

1. En **Navigation bar color**, ingresá `#0F6CBD`.
2. Comprobá el contraste de **4.5:1**.
3. Pulsá **Save**.
4. Abrí **Org settings → Services → Reports**.
5. Comprobá que esté marcada **Conceal user, group, and site names in all reports**.
6. Si estaba desmarcada, marcala y pulsá **Save**.

**Verificación:** Reabrí ambos paneles y comprobá el color y la opción de privacidad.

### 1.3 · Caso DNS · 3 min

**Dónde:** Caso escrito de `contoso.com`

1. Identificá el TXT de verificación `MS=ms12345678`.
2. Identificá el MX que dirige el correo entrante.
3. Explicá el efecto de `v=spf1 -all`.
4. Proponé un SPF si Exchange Online es el único emisor autorizado.

Trabajá sobre el caso de ejemplo sin cambiar DNS.

**Verificación:** Explicá qué registro acredita propiedad, cuál enruta correo entrante y cuál identifica emisores autorizados.

## 2. Licencias por grupo · 15 min

> Antes de asignar E5, predecí quién lo recibirá cuando solo licenciás al grupo padre.

### 2.1 · Puestos y usuarios · 4 min

**Dónde:** Microsoft 365 admin center → Billing → Licenses

1. Comprobá que haya dos puestos E5 disponibles.
2. Abrí **Users → Active users → Add a user**.
3. Creá la primera cuenta con el dominio del laboratorio.
4. Seleccioná **Create user without product license**.
5. Completá el asistente y repetí para la segunda cuenta.

**Verificación:** Ambas cuentas figuran como **Unlicensed**.

### 2.2 · Grupos de seguridad · 4 min

**Dónde:** Microsoft Entra admin center → Groups → All groups → New group

1. Creá el grupo padre con **Security** y membresía **Assigned**.
2. Agregá al primer usuario al grupo padre.
3. Creá el grupo hijo con **Security** y membresía **Assigned**.
4. Agregá al segundo usuario al grupo hijo.
5. Abrí **Members** en el padre e incorporá el grupo hijo con **Add members**.

**Verificación:** El grupo padre muestra directamente al primer usuario y al grupo hijo.

### 2.3 y 2.4 · Asignación inicial y diagnóstico · 4 min

**Dónde:** Microsoft 365 admin center → Billing → Licenses → Microsoft 365 E5 (no Teams)

1. Anotá el contador antes de asignar.
2. Pulsá **Assign licenses**.
3. Seleccioná únicamente el grupo padre.
4. Confirmá con **Assign licenses**.
5. Esperá a que se procese la asignación.
6. Abrí **Users → Active users** y compará ambos usuarios.

**Verificación:** La fila del padre muestra **Assignment type = Group**. Registrá el contador y el estado de cada cuenta.

### 2.5 · Corrección y planes · 3 min

**Dónde:** Billing → Licenses → Microsoft 365 E5 (no Teams)

1. Asigná E5 al grupo hijo con **Assign licenses**.
2. Confirmá que ambos grupos aparecen en la lista.
3. Abrí **Users → Active users** una vez procesada la asignación.
4. Seleccioná al segundo usuario.
5. Abrí **Licenses and apps → Apps**.
6. Anotá los planes visibles incluidos en E5 y cerrá sin guardar.

**Verificación:** El segundo usuario figura con E5. Registrá los planes observados.

| Fase | Usuario A | Usuario B | Puestos E5 usados |
|---|---|---|---|
| Base | | | |
| E5 en el padre | | | |
| E5 en ambos grupos | | | |

## 3. Salud, conectividad y recuperación · 15 min

> ¿Qué evidencia justifica escalar el reporte de Teams y cómo recuperarías el Excel de Finanzas?

### 3.1 · Service Health · 4 min

**Dónde:** Microsoft 365 admin center → Health → Service health

1. Revisá el estado de los servicios en **Overview**.
2. En **Issue history**, anotá el ID, servicio y hora de un aviso o incidente reciente si aparece.
3. Abrí **Customize → Email**.
4. Activá **Send me email notifications about service health**.
5. Seleccioná la dirección principal, los tres tipos de aviso y todos los servicios.
6. Pulsá **Save**.

**Verificación:** Reabrí **Customize → Email** y comprobá las preferencias guardadas.

### 3.2 · Conectividad · 5 min en clase

**Dónde:** Health → Network connectivity → Network connectivity test

1. Prepará dos reportes antes de clase y abrí **Details** en ambos.
2. Compará las salidas a Internet y el punto de entrada de Exchange.
3. Registrá HTTPS y WSS para Copilot por separado.
4. Compará el porcentaje de pérdida UDP para Teams.
5. Anotá las URL señaladas, si aparecen.
6. Contrastá el resultado con **Service Health**.

Si falta un cliente, rotulá sus resultados como simulados.

**Verificación:** Escribí una hipótesis y qué prueba harías para comprobarla.

### 3.3 · Requisitos de Backup · 2 min

**Dónde:** Settings → Microsoft 365 Backup → Go to Pay-as-you-go

1. Localizá **Add a billing policy**.
2. Registrá qué permisos sobre Azure indica el portal.
3. En **Services**, ubicá **Microsoft 365 Backup → Connect a policy**.

**Verificación:** La tarea termina tras identificar la política y los roles **Owner** o **Contributor** sobre la suscripción de Azure.

### 3.4 · Restauración en SharePoint · 4 min

**Dónde:** Caso escrito de un Excel de Finanzas sobrescrito

1. Comprobá si hay una versión válida en el historial.
2. Si el caso requiere Backup, elegí un punto anterior a la sobrescritura.
3. Definí qué contenido recuperar y el destino.
4. Indicá quién aprueba el punto de restauración.
5. Definí cómo comprobarías que el Excel recuperado es correcto.

**Verificación:** Dejá documentada la decisión. El ejercicio es de planificación.

## Evidencia para entregar

- [ ] Mostré dónde se confirma el contacto técnico, qué tema quedó aplicado y cómo se ocultan los nombres en los informes.
- [ ] Identifiqué el registro SPF y expliqué la corrección propuesta.
- [ ] Completé la tabla de licencias y expliqué qué cambio resolvió el caso del usuario B.
- [ ] Registré qué evidencia respalda mi hipótesis sobre Teams y qué prueba haría después.
- [ ] Escribí qué recuperaría, dónde lo validaría y quién daría la aprobación.

**Salida en un minuto.** Explicá a otro administrador qué cambiaste, cómo lo comprobaste y qué dato todavía te falta.
