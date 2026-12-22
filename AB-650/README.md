# AB-650 · Centro de demos

## Validar una demo antes de empezar

Desde la página de la demo, selecciona **Descargar Test-DemoRequisitos.ps1** y usa el comando que muestra esa página. El archivo es autónomo y comprueba las dependencias locales de esa demo, incluida la importación de módulos y la disponibilidad de comandos.

Desde la raíz AB-650 de esta edición, también puedes ejecutar el archivo directamente en Windows PowerShell 5.1 de 64 bits:

~~~powershell
.\Test-DemoRequisitos.ps1 -Demo '02.01'
~~~

El identificador se normaliza: por ejemplo, 02.1, 2-1 y 02.01 son equivalentes. Sin argumentos se muestra un menu con los nombres de las demos, **Todos** y **Salir**. No se solicita conectar al tenant.

~~~powershell
# Mostrar el menu
.\Test-DemoRequisitos.ps1

# Listar sin validar ni instalar
.\Test-DemoRequisitos.ps1 -Listar

# Comprobar una demo: acepta 03.1
.\Test-DemoRequisitos.ps1 -Demo 03.1

# Instalar solo los modulos faltantes o sin version compatible, y revalidar
.\Test-DemoRequisitos.ps1 -Demo 03.1 -Instalar

# Validacion global previa al curso
.\Test-DemoRequisitos.ps1 -Demo Todos

# Preparar las dependencias de todos los demos (requiere autorizacion)
.\Test-DemoRequisitos.ps1 -Demo Todos -Instalar
~~~

**Diagnostico:** OK = modulo importado y comandos disponibles; FALTANTE = no visible en esta consola; VERSION = no hay una version compatible; IMPORTACION = existe una version compatible pero no carga o falta un comando; VALIDACION = fallo o timeout del proceso aislado. Los mensajes incluyen la accion recomendada y el resumen final. Las versiones de Graph se mantienen fijadas en 2.41.2 para los scripts de estas demos.

El modo predeterminado es de solo lectura. -Instalar instala desde PSGallery para CurrentUser, sin alterar el tenant ni la politica de ejecucion; no reinstala modulos que cumplen la comprobacion. Si el problema es una importacion rota o PowerShellGet, lo informa en lugar de forzar una reparacion global. Si la instalacion falla, revisa el mensaje y repite la validacion en una consola nueva. El codigo de salida es 0 si todo esta validado, 1 si hay requisitos pendientes, 2 si la entrada o el host no son compatibles; -Listar y salir devuelven 0. Ejecuta el archivo directamente, no mediante dot-sourcing.

Para DNS en modo simulacion usa -Demo 01.02 -Simulacion. La autenticacion, licencias y permisos del tenant se comprueban al conectar en cada demo.

Plantilla maestra.


## Interfaz de presentación (estilo SC-500)

El índice central usa tarjetas por laboratorio, filtros y búsqueda. Define el tenant una vez; el dominio se propaga por la URL a cada demo. El visor único mantiene las 20 demos juntas: desde **Abrir demo** puedes elegir cualquiera en el menú lateral, recorrer anterior/siguiente, marcar presentada y volver al índice. No abras los archivos HTML de cada demo por separado; `index.html` es el único punto de entrada. Puedes abrir directamente una demo *dentro del índice* con un fragmento como `index.html#demo=02.01`. Usa **Marcar presentada** para el seguimiento docente local; no implica que una operación haya sido validada en el tenant.

En cada demo, **Guía de ejecución** muestra su progreso y navegación por pasos. Selecciona **Paso a paso** para reducir el scroll o **Todos los pasos** para revisar el guion completo. Los formularios, comandos, guías gráficas y comprobaciones originales se conservan. El seguimiento se guarda en el navegador cuando el almacenamiento local está disponible. No se ejecuta ningún comando desde la página.

## Preparación para cada alumno

1. Clona el repositorio autorizado en **cualquier carpeta** (no se exige `C:\clases`). Si ya lo tienes, desde la raíz del repositorio revisa `git status` y actualiza con `git pull --ff-only origin main` únicamente si no hay cambios locales pendientes. No uses `git reset --hard`.
2. Abre Windows PowerShell con `powershell.exe -NoProfile`. Desde cualquier ubicación inicia el curso usando el bloque siguiente; indica la ruta completa de `AB-650` en tu copia local:

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta del curso (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','lab-00\template\demo-01-licencias\index.html')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
Start-Process .\index.html
}
```

3. En el panel aplica **tu dominio real** y elige el demo. Cada demo muestra su ruta, requisitos y Paso 0; los botones de copia preparan la carpeta desde cualquier ubicación. Usa ese bloque en cada ventana nueva. Si abres la página en línea, especifica la carpeta local clonada o déjala en blanco para que PowerShell la solicite.
4. Ejecuta lectura/validación antes de una acción de escritura. Usa una sesión por servicio/actor cuando el demo lo indique. Mantén variables en la sesión entre pasos y conserva los archivos locales para limpieza. No publiques claves, códigos, archivos de configuración o estado.

| Mensaje | Qué comprobar |
|---|---|
| Script no reconocido | Paso 0 y `Test-Path -LiteralPath '.\scripts\archivo.ps1'`; no ejecutar desde otro laboratorio. |
| Archivo o CSV faltante | Revisa la carpeta y actualiza el repositorio; usa el archivo de entrada especificado. |
| Get-MgUser no reconocido | Comprueba el módulo Microsoft.Graph.Users; instala si está autorizado y abre una consola limpia. |
| No connection available | Conecta de nuevo al servicio correcto, comprueba la identidad y continúa en esa misma ventana. |
| 404 de un UPN | Confirma el UPN exacto en el inventario; no uses el ejemplo como si fuera una cuenta. |
| Licencias insuficientes | Revisa pendientes frente a disponibles; no fuerces ni retires asignaciones de terceros. |
| 403, MFA, consentimiento o servicio degradado | Revisa permisos, identidad, políticas y Service Health; no elimines controles para avanzar. |

## Iniciar el panel

Clona o actualiza el repositorio, abre esta carpeta en PowerShell y ejecuta:

```powershell
Start-Process .\index.html
```

En el índice único, introduce el prefijo o dominio real `.onmicrosoft.com` y selecciona **Aplicar a las 20 demos**. El tenant se propaga a cada demo, cuyo campo queda de solo lectura; no necesitas volver a escribirlo. Usa **Cambiar tenant** en la barra del visor para modificar el valor global. El dominio se conserva localmente en el navegador y en el fragmento de navegación de esta página; no publiques la URL con un dominio real. Cambiar el tenant del índice no cambia las conexiones PowerShell existentes: desconecta y autentícate nuevamente en el entorno autorizado. Los alias y otras opciones locales siguen siendo configurables.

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
| 02.1 Buzones compartidos | Disponible (apertura y entrega verificadas; guía renovada con portal, PowerShell, diagnóstico y reinicio) | [Guía y scripts](lab-02/template/demo-01-buzones/README.md) |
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


## PowerShell y versión gráfica

Los 20 demos incluyen apoyos visuales organizados por paso; la demo 02.01 muestra los comandos nativos de PowerShell como ruta principal y la alternativa gráfica desplegable del portal en cada paso, junto con automatización opcional. En cada página abre **Versión gráfica** o **Apoyo visual** bajo el paso; el botón *Mostrar todas las rutas gráficas* despliega las rutas de navegación y las evidencias. Los enlaces dirigen a los centros de administración reales y documentación oficial. No se muestran pantallas falsas de Microsoft 365. Los pasos de preparación local, diagnóstico parcial y simulación se identifican expresamente; nunca se repite una escritura en ambas modalidades. Para pasos con estado/respaldos, usa un solo ciclo de ejecución y verificación.
