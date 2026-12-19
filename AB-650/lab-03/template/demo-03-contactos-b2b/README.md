# Demo 03.3 — Contactos externos e invitados B2B

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-03\template\demo-03-contactos-b2b`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-ExternalDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
foreach ($ab650Module in @('ExchangeOnlineManagement','Microsoft.Graph.Authentication')) {
    if (!(Get-Module -ListAvailable -Name $ab650Module)) { Write-Warning "Modulo faltante: $ab650Module. Revisa los requisitos antes de continuar." }
}
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** Usa Exchange y Graph en sesiones separadas. Un 403 de invitación B2B requiere revisar políticas y habilitaciones; no debilites las reglas globales.


Contacto real de Exchange, invitación B2B, diagnóstico de reglas y simulación del flujo.

## Abrir guía

Desde la carpeta de este demo (realiza Paso 0): `Start-Process .\index.html`.

O desde la carpeta del demo: `Start-Process .\index.html`.

Introduce el dominio real en el índice o en la página. No utilices el marcador de ejemplo. Los botones de copia preparan la carpeta automáticamente. No ingreses credenciales en la página.

## PowerShell

Requisitos: tenant de práctica autorizado, Windows PowerShell 5.1, módulo Microsoft.Graph.Authentication para Graph. Para Contact utiliza ExchangeOnlineManagement en una ventana separada. Si hay conflictos de autenticación/ensamblados, abre una sesión con `powershell.exe -NoProfile`. Inspecciona el script antes de ejecutarlo.

Desde la carpeta del demo, ejecuta cada modo por separado. Los modos de escritura requieren `-Apply` y confirmación explícita. Sustituye los marcadores locales:

```powershell
$tenant = Read-Host 'Dominio real .onmicrosoft.com'
$admin = Read-Host 'UPN administrador de Exchange del tenant'
& '.\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Contact -Apply -Admin $admin
& '.\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Guest -Apply
& '.\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Policy
& '.\scripts\Invoke-ExternalDemo.ps1' -Tenant $tenant -Mode Summary
```

Las rutas mostradas ya corresponden a la carpeta del demo.

## Evidencia y límites

Contacto verificado. La invitación al dominio ficticio devolvió 403; no se confirmó la causa exacta ni la creación del invitado. La política general y el inventario fueron consultados; la agrupación corregida forma parte de esta versión. No cambies defensas ni uses direcciones de terceros. Simulación didáctica, no sesión real de invitados.

## Explicación docente

¿Por qué un contacto puede existir y una invitación B2B ser rechazada? Son objetos y controles distintos.

## Referencias

- [Contactos de correo — Exchange Online](https://learn.microsoft.com/exchange/recipients-in-exchange-online/manage-mail-contacts)
- [Invitaciones — Microsoft Graph](https://learn.microsoft.com/graph/api/invitation-post)
- [Configuración de colaboración externa](https://learn.microsoft.com/entra/external-id/external-collaboration-settings-configure)


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Crear contacto (Acción alternativa)

- **Ruta:** [Exchange admin center](https://admin.exchange.microsoft.com/) → Recipients → Contacts → Add a mail contact.
- **En pantalla:** Crea AB650 Woodgrove - AP Desk, alias ab650-l3-apdesk y dirección ficticia exacta del script; reutiliza solo si coincide. No envíes correo fuera del laboratorio.
- **Evidencia:** Tipo MailContact y dirección externa visible.
- [Documentación oficial: Contactos de correo](https://learn.microsoft.com/en-us/exchange/recipients-in-exchange-online/manage-mail-contacts).

### Paso 2 — Invitar B2B (Acción alternativa)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Nuevo usuario → Invitar usuario externo.
- **En pantalla:** Usa únicamente una dirección externa controlada y autorizada para la práctica, o detente antes de enviar si solo vas a mostrar campos. La dirección ficticia del script no representa un destinatario real. No cambies defensas si aparece 403.
- **Evidencia:** Solicitud pendiente/denegada según política; no afirmar aceptación.
- [Documentación oficial: Invitación B2B](https://learn.microsoft.com/en-us/azure/active-directory/active-directory-create-users-external).

### Paso 3 — Consultar política B2B (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → External Identities → External collaboration settings.
- **En pantalla:** Revisa quién puede invitar y restricciones de colaboración. Contrasta Cross-tenant access settings si corresponde, sin modificar políticas.
- **Evidencia:** Política visible; un allow general no prueba que la invitación se permita.
- [Documentación oficial: Configuración de colaboración externa](https://learn.microsoft.com/en-us/azure/active-directory/external-identities/external-collaboration-settings-configure).

### Paso 4 — Inventariar invitados (Lectura)

- **Ruta:** [Microsoft Entra admin center](https://entra.microsoft.com/) → Entra ID → Usuarios → Todos los usuarios → Filtro User type = Guest.
- **En pantalla:** Consulta lista y estado de invitación cuando esté disponible; abre una cuenta autorizada para comprobar propiedades.
- **Evidencia:** Invitados visibles; agrupación y conteo exactos requieren el script.
- [Documentación oficial: Invitación B2B](https://learn.microsoft.com/en-us/azure/active-directory/active-directory-create-users-external).
