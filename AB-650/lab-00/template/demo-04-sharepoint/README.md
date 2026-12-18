# AB-650 · Demo 00.4 — SharePoint, documentos y permisos reproducibles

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
$tenant = "TU-TENANT.onmicrosoft.com"
$reader = "demo-reader"
$original = "C:\ruta\Contoso_Finance_Policy.docx"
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
