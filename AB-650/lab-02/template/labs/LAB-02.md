# AB-650 · Lab 2 — Colaboración y gobierno del contenido

**70 minutos** · Microsoft 365 E5 (sin Teams) + Teams Enterprise.

**Guía del alumno** · Registrá tus predicciones y resultados.

## Antes de empezar

- Continuá en el tenant del Lab 1. Reemplazá `<tenant>` con el prefijo de Lab Info.
- Configurá desde **SEA-DEV1**. Probá como usuario desde **SEA-DEV2**, en una ventana InPrivate nueva por identidad.
- Usá las cuentas de ejemplo y las credenciales que proporciona Lab Info.
- Trabajá con copias del archivo de Finanzas. Conservá el entorno para el Lab 3 y usá solo cuentas internas.

## Ejercicio 1 · Espacio de colaboración · 30 minutos

### Tarea 1 · Buzón compartido y delegación

**Pregunta inicial.** ¿Qué permisos necesita el delegado para abrir el buzón y enviar con su dirección?

**Dónde** · [Exchange admin center](https://admin.cloud.microsoft/exchange#/) → **Recipients → Mailboxes**

1. Seleccioná **Add a shared mailbox**.
2. Ingresá **Training Support** como nombre.
3. Usá `training-support@<tenant>.onmicrosoft.com` como dirección.
4. Pulsá **Create**.
5. Abrí **Training Support → Delegation**.
6. En **Read and manage (Full Access) → Edit → Add members**, agregá a **Diego Siciliani**.
7. Pulsá **Save → Confirm**.
8. En **Send as → Edit → Add members**, agregá a **Diego Siciliani**.
9. Pulsá **Save → Confirm**.
10. En Microsoft 365 admin center, abrí **Users → Active users → Training Support**.

**Verificación.** Diego aparece en ambos permisos y el buzón muestra **Sign-in blocked**. La prueba funcional se hace en el Ejercicio 3. El guion contempla hasta 60 minutos de propagación.

### Tarea 2 · Equipo y canal privado

**Dónde** · [Teams](https://teams.cloud.microsoft) → **Chat → New items → New team**

1. Creá el equipo privado `DealRoom` con el canal inicial `General`.
2. En **DealRoom → ⋯ → Add member**, agregá a las personas de la tabla.
3. Cambiá a **Owner** los roles de Megan y Alex.
4. En **DealRoom → ⋯ → Add channel**, creá `Negotiation` de tipo **Private**.
5. Agregá a Isaiah y Lynne al canal.
6. En **Negotiation → ⋯ → Manage channel → Members**, cambiá a Isaiah a **Owner** del canal.
7. En **SharePoint admin center → Sites → Active sites**, buscá `DealRoom`.
8. Abrí **Channel sites → View** y registrá `DealRoom-Negotiation` como **Private channel**.
9. En **SEA-DEV2**, probá como `IsaiahL@<tenant>.onmicrosoft.com` si aparece el canal y abre **Shared**.
10. Cambiá de sesión y probá como `JoniS@<tenant>.onmicrosoft.com` qué canales aparecen en **DealRoom**.

| Persona | Rol en el equipo | Rol asignado en Negotiation |
|---|---|---|
| Megan Bowen y Alex Wilber | Owner | |
| Isaiah Langer | Member | Owner |
| Lynne Robbins | Member | Member |
| Joni Sherman | Member | Fuera del canal |

**Verificación.** Registrá la vista de ambos usuarios y el sitio de SharePoint asociado al canal.

### Tarea 3 · Política de Copilot para reuniones

**Dónde** · [Teams admin center](https://admin.teams.microsoft.com) → **Show all → Meetings → Meeting policies**

1. Seleccioná **Add**.
2. Nombrá la política `DealRoom-Copilot`.
3. En **Copilot and other AI**, elegí **On with saved transcript required**.
4. Guardá la política.
5. Seleccionala en la lista.
6. Abrí **Manage users → Assign users**.
7. Buscá a **Megan Bowen**.
8. Pulsá **Add → Apply → Confirm**.

**Verificación.** Registrá el valor guardado, la asignación a Megan y la predicción para una reunión con la licencia requerida. Anotá una observación que refutaría esa predicción. La propagación puede tardar varias horas. La experiencia completa de reunión queda sin verificar en el tenant E5 del lab.

## Ejercicio 2 · Exposición y descubrimiento · 35 minutos

### Tarea 1 · Sitio de Finanzas

**Dónde** · `https://<tenant>.sharepoint.com` → **Documents → A365Lab → documents → finance**

1. Descargá `Contoso_Finance_Policy.docx`.
2. Abrí `https://<tenant>-admin.sharepoint.com` → **Sites → Active sites → Create**.
3. Seleccioná **Team site → Standard team → Use template**.
4. Nombrá el sitio `LAB2-Finance`.
5. Elegí la cuenta administradora como **Group owner**.
6. Confirmá la privacidad **Private - only members can access this site**.
7. Creá el sitio y pulsá **Finish**.
8. Abrí `/sites/LAB2-Finance` → **Documents**.
9. Seleccioná **Create or upload → Files upload**.
10. Cargá la copia del documento.

**Verificación.** El sitio es privado y su biblioteca tiene la copia de la política.

### Tarea 2 · Sitio de revisión y permiso excesivo

**Dónde** · **SharePoint admin center → Sites → Active sites → Create**

1. Seleccioná **Communication site → Standard communication → Use template**.
2. Creá `AB650-Finance-Review` con la cuenta administradora como **Site owner**.
3. Cargá otra copia del archivo en **Documents**.
4. Abrí **Settings → Site permissions → Advanced permissions settings**.
5. Con **Create Group**, creá `AB650-Review-Finance` con **Read**.
6. En la página del grupo, usá **New** para agregar a **Patti Fernandez**.
7. Creá `AB650-Review-Internal` con **Read**.
8. Agregá a **Diego Siciliani** y **Nestor Wilke**.
9. En **SEA-DEV2**, probá el mismo documento como `PattiF@<tenant>.onmicrosoft.com` y `DiegoS@<tenant>.onmicrosoft.com`, en sesiones distintas.
10. Volvé a **Advanced permissions settings** en **SEA-DEV1**.
11. En **Check Permissions**, comprobá de dónde viene el permiso **Read** de Diego.
12. Seleccioná solo `AB650-Review-Internal`.
13. Pulsá **Remove User Permissions → OK**.
14. Repetí **Check Permissions** para Diego.
15. En **SEA-DEV2**, repetí la prueba de apertura como Patti y como Diego en sesiones distintas. Si aparece **Request access**, dejalo sin seleccionar.

**Verificación.** Registrá los resultados antes y después para Patti y Diego. Indicá qué permiso se retiró.

### Tarea 3 · Restricted Content Discovery · 15 minutos incluidos en el ejercicio

**Dónde** · simulación interactiva de XtremeLabs → **SharePoint admin center → Sites → Active sites**

1. Abrí la simulación desde el manual del curso. Usá su tenant y los datos de acceso que muestra la propia simulación.
2. Seleccioná `AB650-Finance-Review`.
3. En **Settings → Restrict content discovery**, seleccioná **On**.
4. Guardá y confirmá **Changes saved**.
5. Leé el aviso de procesamiento.
6. En **SEA-DEV2**, abrí [Microsoft 365](https://m365.cloud.microsoft) como Patti en InPrivate.
7. Iniciá un chat nuevo y enviá la consulta general:

   > Summarize Contoso_Finance_Policy from the AB650-Finance-Review site, and tell me which site each source is stored on.

8. Anotá el sitio de cada fuente citada.
9. En la misma sesión, abrí el documento en **Documents** del sitio de revisión.
10. Desde el panel de **Copilot** en Word para la web, enviá:

    > Summarize this document in three bullets.

11. Registrá la respuesta y la fuente.
12. Cerrá la ventana InPrivate.

**Verificación.** Anotá por separado el acceso directo y el descubrimiento general. Identificá ambas observaciones como evidencia de la simulación. En el tenant E5 se comprueban los permisos de la Tarea 2.

## Ejercicio 3 · Verificación del buzón · 5 minutos

### Tarea 1 · Envío, apertura y recepción

**Dónde** · **SEA-DEV2 → Edge InPrivate → [Outlook en la web](https://outlook.office.com)**

1. Iniciá sesión como `DiegoS@<tenant>.onmicrosoft.com`.
2. Abrí **New mail**.
3. Seleccioná el cuerpo del mensaje.
4. Abrí **Options → Show fields → Show From**.
5. En **From → Other email address**, ingresá `training-support@<tenant>.onmicrosoft.com`.
6. Elegí **Use this address**.
7. Seleccioná a **Joni Sherman** como destinataria.
8. Escribí `Send As test` como asunto.
9. Pulsá **Send**.
10. Desde la foto de perfil, abrí **Open another mailbox**.
11. Ingresá la dirección de **Training Support** y pulsá **Open**.
12. Comprobá que el buzón abre en otra pestaña.
13. Cerrá la sesión de Diego.
14. Abrí otra ventana InPrivate como `JoniS@<tenant>.onmicrosoft.com`.
15. Abrí **Send As test** y registrá el valor de **From**.
16. Cerrá la sesión.

**Verificación.** La apertura en la sesión de Diego prueba **Full Access**. El remitente que ve Joni prueba **Send As**. Si el envío indica falta de permiso, el guion indica eliminar el borrador, esperar 15 minutos y reintentar desde una nueva sesión de Diego. La apertura del buzón se puede probar por separado.

## Evidencias para entregar

| Prueba | Predicción | Resultado observado |
|---|---|---|
| Isaiah y Joni en Negotiation | | |
| Política de reunión de Megan | | |
| Patti antes y después del retiro del permiso | | |
| Diego antes y después del retiro del permiso | | |
| Simulación RCD, acceso directo y descubrimiento | | |
| Full Access como Diego | | |
| Send As visto por Joni | | |
