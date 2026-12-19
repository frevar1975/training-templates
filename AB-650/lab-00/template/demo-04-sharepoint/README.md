# AB-650 · Demo 00.4 — SharePoint, documentos y permisos reproducibles

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-00\template\demo-04-sharepoint`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-SharePointDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('Microsoft.Graph.Authentication','Microsoft.Graph.Users')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Obtén Contoso_Finance_Policy.docx del material autorizado. Introduce la ruta local completa, comprueba el archivo y el nombre del sitio/cuenta de prueba. No distribuyas el documento original en Git.


Plantilla maestra reutilizable.

## Objetivo
Preparar la estructura de carpetas y el documento requerido por Lab 0. Después, demostrar un ciclo repetible de permisos sobre un archivo de texto **ficticio independiente**, conservando el documento requerido por el curso y todas las asignaciones preexistentes. No se exponen contenidos originales, nombres reales, dominios privados ni direcciones de documentos en el repositorio.

## Requisitos
- PowerShell y Microsoft.Graph.Authentication, Microsoft.Graph.Users.
- Cuenta con acceso al sitio de práctica autorizado y permisos delegados de Graph. Los pasos de lectura consultan Sites.Read.All, Files.Read.All y User.Read.All; las acciones piden Files.ReadWrite.All. Ser administrador global no equivale a tener derechos de edición en un sitio.
- Archivo Contoso_Finance_Policy.docx obtenido del material autorizado del centro. No lo vuelvas a subir a GitHub.
- Cuenta ficticia interna de prueba, autorizada para recibir acceso de lectura al archivo ficticio. E5 Developer no es una licencia general de capacitación.

## Preparar una sola vez
En la carpeta de este demo, define localmente el dominio y la cuenta de prueba. No los incluyas en un commit. Abre `index.html` desde el panel central.

```powershell
$tenant = (Read-Host 'Dominio real del tenant autorizado').Trim()
if ($tenant -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*(?:\.[A-Za-z0-9][A-Za-z0-9-]*)+$' -or $tenant -match '^(tu-tenant|yourtenant|your-tenant)\.') { throw 'Dominio no valido o de ejemplo.' }
$reader = "demo-reader"
$original = (Read-Host 'Ruta completa del archivo Contoso_Finance_Policy.docx autorizado').Trim().Trim('"')
if (!(Test-Path -LiteralPath $original -PathType Leaf) -or (Split-Path $original -Leaf) -ne 'Contoso_Finance_Policy.docx') { throw 'Archivo requerido no encontrado o nombre incorrecto.' }
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -Stage Bootstrap -OriginalFile $original
# Revisar: crea solamente recursos ausentes. Si el documento ya existe, conserva su contenido.
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -Stage Bootstrap -OriginalFile $original -Apply
```

## Repetir en cada clase
La primera ejecución sin -Apply es de vista previa. Las etapas que modifican recursos están sujetas a confirmación. Usa siempre el mismo archivo de estado local del ciclo.

```powershell
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -RecipientAlias $reader -Stage Prepare
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -RecipientAlias $reader -Stage Prepare -Apply
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -RecipientAlias $reader -Stage Detect
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -RecipientAlias $reader -Stage Remediate
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -RecipientAlias $reader -Stage Remediate -Apply
.\scripts\Invoke-SharePointDemo.ps1 -TenantDomain $tenant -RecipientAlias $reader -Stage Validate
```

Si Validate confirma la retirada del permiso temporal y conserva los IDs originales, el estado pasa a Completed y puedes iniciar otro ciclo. No borres el estado local mientras quede una asignación activa o pendiente. Si aparece Pending, revisa los permisos manualmente con un administrador autorizado; el script no intenta eliminar permisos ambiguos. El archivo local `state.local.json` (ignorado por Git) contiene identificadores de permisos, no credenciales. No lo publiques ni lo compartas.

## Caso de diagnóstico: 403
Una lectura exitosa no implica permiso de escritura. Si el POST devuelve 403, comprueba las autorizaciones delegadas y el acceso de edición del usuario en SharePoint. Si una operación falla, revisa el estado real antes de seguir; el script solo confirma carpetas/archivos al recibir un ID válido. No amplíes permisos de la biblioteca ni del sitio innecesariamente.

## Alcance de la validación
La retirada de un permiso directo no prueba ausencia completa de acceso por grupos o permisos del sitio. La validación compara identificadores originales y el nuevo identificador, pero no demuestra que todos los derechos efectivos permanezcan idénticos. La API de SharePoint no devuelve siempre datos de herencia. El procedimiento conserva el documento requerido, no elimina otros archivos y no genera enlaces públicos ni envía invitaciones por correo. Los comandos manuales ya se practicaron, pero este nuevo script integrado debe probarse en un entorno controlado antes de impartir la clase.

## Referencias oficiales
- [Crear carpetas](https://learn.microsoft.com/graph/api/driveitem-post-children)
- [Carga simple](https://learn.microsoft.com/graph/api/driveitem-put-content)
- [Invitar un destinatario](https://learn.microsoft.com/graph/api/driveitem-invite)
- [Permisos de un archivo](https://learn.microsoft.com/graph/api/driveitem-list-permissions)
- [Recurso permission](https://learn.microsoft.com/graph/api/resources/permission)
- [Rol de administrador de SharePoint](https://learn.microsoft.com/sharepoint/sharepoint-admin-role)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Ubicar sitio y archivo (Parcial)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → Microsoft 365 admin center → Centros de administración → SharePoint → Sitio raíz → Documentos.
- **En pantalla:** Identifica la biblioteca predeterminada y confirma la cuenta ficticia lectora. En Explorador ubica el DOCX autorizado del curso; la variable de ruta no existe en el portal.
- **Evidencia:** Identidad y fuente de contenido identificadas.
- [Documentación oficial: Permisos de sitio](https://learn.microsoft.com/en-us/sharepoint/customize-sharepoint-site-permissions).

### Paso 2 — Preparar carpetas y documento (Acción alternativa)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → Sitio raíz → Documentos → Nuevo → Carpeta → Cargar → Archivos.
- **En pantalla:** Crea si faltan A365Lab, documents y finance en ese orden. Carga el Contoso_Finance_Policy.docx autorizado en finance solo si no existe; crea el TXT ficticio separado AB650-Permisos-Demo.txt según el ejercicio.
- **Evidencia:** Documento original preservado; archivo de prueba independiente.
- [Documentación oficial: Uso compartido de archivos](https://support.microsoft.com/en-gb/sharepoint/sharepoint-sharing-and-permissions/share-sharepoint-files-or-folders).

### Paso 3 — Conceder lectura de prueba (Acción alternativa)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → Documentos → A365Lab/documents/finance → AB650-Permisos-Demo.txt → Administrar acceso.
- **En pantalla:** Comparte solo el TXT con la cuenta interna de prueba mediante Personas específicas y permiso de lectura; comprueba que no haya permisos previos. Guarda evidencia de lo concedido.
- **Evidencia:** Acceso de lectura identificable; no se comparte el DOCX.
- [Documentación oficial: Uso compartido de archivos](https://support.microsoft.com/en-gb/sharepoint/sharepoint-sharing-and-permissions/share-sharepoint-files-or-folders).

### Paso 4 — Detectar permiso (Lectura)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → AB650-Permisos-Demo.txt → Administrar acceso → Personas / Vínculos.
- **En pantalla:** Comprueba acceso del lector y distingue acceso directo, vínculos y permisos heredados. No cambies otros accesos.
- **Evidencia:** Permiso de prueba observable; puede no representarse como el mismo ID de Graph.
- [Documentación oficial: Uso compartido de archivos](https://support.microsoft.com/en-gb/sharepoint/sharepoint-sharing-and-permissions/share-sharepoint-files-or-folders).

### Paso 5 — Retirar acceso de prueba (Acción alternativa)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → AB650-Permisos-Demo.txt → Administrar acceso → Acceso de prueba.
- **En pantalla:** Quita exclusivamente el acceso directo o vínculo específico concedido en la ruta visual; si hay otro acceso efectivo, investígalo. No uses Detener uso compartido de todo el archivo.
- **Evidencia:** Se retira el permiso seleccionado y se conservan los demás.
- [Documentación oficial: Uso compartido de archivos](https://support.microsoft.com/en-gb/sharepoint/sharepoint-sharing-and-permissions/share-sharepoint-files-or-folders).

### Paso 6 — Verificar conservación (Parcial)

- **Ruta:** [SharePoint (desde Microsoft 365)](https://admin.cloud.microsoft/) → Documentos → finance → Administrar acceso.
- **En pantalla:** Revisa el TXT y el DOCX. Si quieres repetir, conserva evidencia anterior. Para IDs, archivo de estado y verificación exacta de Graph, usa la ruta PowerShell completa.
- **Evidencia:** Original y demás accesos intactos; solo se revoca el permiso de prueba.
- [Documentación oficial: Permisos de sitio](https://learn.microsoft.com/en-us/sharepoint/customize-sharepoint-site-permissions).
