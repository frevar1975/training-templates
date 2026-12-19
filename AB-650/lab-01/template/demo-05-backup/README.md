# AB-650 · Demo 01.5 — Backup y recuperación

## Paso 0 — Ubicación y comprobación previa (obligatorio)

**Carpeta relativa a la raíz del curso:** `lab-01\template\demo-05-backup`. No importa en qué carpeta se instaló el repositorio; no copies rutas de otra máquina. Abre Windows PowerShell 5.1 con `powershell.exe -NoProfile` (salvo que el demo indique otra versión). Ejecuta el siguiente bloque completo desde cualquier carpeta. Escribe la ruta absoluta de esta demo, la que contiene su `index.html`. Alternativamente, desde el panel local, usa **Copiar preparación**; detecta la carpeta y los botones de los pasos incluyen la comprobación.

```powershell
. {
$ab650Folder = (Read-Host 'Ruta COMPLETA de la carpeta de este demo (contiene index.html)').Trim().Trim('"')
if ($ab650Folder -notmatch '^(?:[A-Za-z]:\\|\\\\)') { throw 'Indica una ruta absoluta de Windows.' }
if (!(Test-Path -LiteralPath $ab650Folder -PathType Container)) { throw "Carpeta no encontrada: $ab650Folder" }
foreach ($ab650File in @('index.html','scripts\Invoke-BackupRecoveryDemo.ps1')) {
    if (!(Test-Path -LiteralPath (Join-Path $ab650Folder $ab650File) -PathType Leaf)) { throw "Falta $ab650File. Verifica la carpeta y los archivos del repositorio." }
}
if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere PowerShell 5.1 o posterior, segun los requisitos del demo.' }
Set-Location -LiteralPath $ab650Folder -ErrorAction Stop
Get-Location
}
```

Si aparece un módulo faltante, instálalo solo con autorización: `Install-Module -Name <nombre> -Scope CurrentUser -Repository PSGallery` (sustituye el marcador por el nombre). No cambies globalmente la política de ejecución ni ignores errores. Si hay conflicto de ensamblados, usa una ventana limpia por servicio y repite Paso 0. Después de comprobar la ubicación, los scripts se ejecutan con `.\scripts\...` desde esta carpeta. Todas las variables y funciones de pasos previos deben permanecer en la misma sesión; al cambiar de ventana repite los pasos de conexión e inicialización. Confirma siempre la identidad y tenant antes de aplicar. Los archivos de estado y configuraciones locales no deben publicarse.

**Prerrequisito específico:** La simulación es local. Conserva $demoRoot, $produccion y $backup en la misma consola; no actives facturación ni pruebas.


Plantilla maestra reutilizable.

## Objetivo

Entender los requisitos reales de Microsoft 365 Backup y planificar una recuperación selectiva. Simular localmente un documento financiero sobrescrito después de un punto de recuperación, recuperar solo ese documento y verificar que se preserva una actualización válida de otro archivo.

## Requisitos y límites

- Windows PowerShell 5.1. No se requieren módulos Graph, credenciales ni suscripción Azure para ejecutar la simulación local.
- Para la inspección visual, usa un tenant autorizado y un usuario con los permisos de lectura apropiados.
- **No crear ni conectar una política de facturación, activar Backup, configurar protección ni efectuar restauraciones reales.** Microsoft 365 Backup se ofrece con facturación de pago por consumo; no se presupone incluido en E5. El ejercicio no genera consumo.
- La simulación es un conjunto de archivos ficticios en LocalAppData. No equivale a Microsoft 365 Backup ni garantiza características, seguridad, retención, frecuencia o rendimiento del servicio real.
- No uses ni publiques datos de producción, URLs de informes, identificadores de tenant ni credenciales.

## Abrir la guía interactiva

Desde esta carpeta:

```powershell
Start-Process .\index.html
```

El index central transmite el dominio como referencia para la inspección; la simulación local no usa el tenant. La guía incluye el paso a paso con botones para copiar comandos.

## Inspeccionar los requisitos reales

En [Microsoft 365 Admin Center](https://admin.cloud.microsoft/), navega a Settings > Microsoft 365 Backup. Consulta el estado y los requisitos de configuración, incluido el vínculo con una política de facturación de Azure. La pantalla varía por rol o estado del tenant. Detente antes de conectar cualquier política o proteger contenidos. No modifiques políticas existentes.

## Simulación reutilizable

```powershell
.\scripts\Invoke-BackupRecoveryDemo.ps1
```

El script se ejecuta localmente y genera una carpeta única en %LOCALAPPDATA%\AB650\BackupDemo con dos subcarpetas (Produccion y Backup). No utiliza ninguna API de Microsoft 365 ni Azure y no elimina archivos anteriores. Cada ejecución crea una nueva carpeta con datos ficticios. Para una ejecución docente paso a paso, usa los siete pasos de index.html.

### Escenario esperado

| Momento | Finanzas | Inventario |
|---|---:|---:|
| Punto de recuperación ficticio | 100000 | 150 |
| Modificación incorrecta y actualización legítima | 0 | 180 |
| Recuperación selectiva simulada | 100000 | 180 |

Los valores son ficticios y no representan dinero ni información real. Al restaurar solo Finanzas.txt, Inventario conserva su modificación legítima. Si se restauraran ambos archivos desde el punto anterior, Inventario perdería su actualización. El ejercicio no realiza esa restauración completa.

### Validación

Se comprueba SHA256:

- FinanzasRecuperado: True (contenido idéntico a la copia).
- InventarioConservado: True (contenido idéntico al estado actualizado, no al backup).
- CopiasLocalesIntactas: True (ambas copias se mantienen sin cambios).

Los dos primeros controles se practicaron manualmente; el script reúne los pasos y añade el tercero. Si algo falla, revisa la carpeta aislada; no alteres otros archivos ni borres información. Ejecuta nuevamente para repetir con datos y carpeta nuevos.

## Conceptos para la clase

- **RPO**: objetivo de punto de recuperación, es decir, la pérdida temporal de datos que el negocio tolera.
- **RTO**: objetivo de tiempo de recuperación, es decir, el tiempo de indisponibilidad tolerable.
- **Granular frente a completa**: selecciona el alcance mínimo que permita recuperar el dato afectado. En el escenario se evita revertir otros cambios posteriores.
- **Integridad y aceptación**: verificar el hash apoya la comprobación de identidad de contenido. En un caso real valida también datos de negocio, permisos, dependencias y aceptación por el propietario.
- **Microsoft 365 Backup real**: para la recuperación granular de SharePoint, consulta la documentación vigente. La opción Selected content only requiere el rol SharePoint Backup Admin y un sitio protegido con un punto de restauración dentro de los últimos 14 días; para puntos más antiguos, la documentación indica restauración completa del sitio. Este ejercicio no demuestra la disponibilidad real del servicio ni simula plazos o compromisos de SLA.

## Solución de problemas

- Si no aparece Microsoft 365 Backup, revisa el rol y la disponibilidad del servicio. No habilites facturación para completar esta demo.
- Si faltan variables de la práctica manual, inicia el paso 3 en una nueva carpeta o usa el script integrado.
- Si la validación devuelve False, no declares recuperación exitosa: revisa las rutas de la ejecución, origen de la copia y contenido.
- El script integrado y la apariencia de la página requieren una prueba en el equipo de destino.

## Documentación oficial

- [Configurar Microsoft 365 Backup](https://learn.microsoft.com/en-us/microsoft-365/backup/backup-setup)
- [Modelo de precios de Microsoft 365 Backup](https://learn.microsoft.com/en-us/microsoft-365/backup/backup-pricing)
- [Restaurar datos en Microsoft 365 Backup](https://learn.microsoft.com/es-es/microsoft-365/backup/backup-restore-data)
- [Lab 1 oficial de AB-650](https://microsoftlearning.github.io/AB-650T00_administer_microsoft_365_and_ai_services/Instructions/Labs/LP1/01-operate-microsoft-365-tenant.html)

**Adaptación docente:** se inspecciona la interfaz real y se ejecuta una simulación local de planificación y aceptación; no se configura facturación ni se realizan copias o restauraciones mediante Microsoft 365 Backup.


## Alternativa gráfica por paso

Abre el portal indicado con la identidad de laboratorio correspondiente. Las rutas son guías de navegación, no capturas de un tenant; los nombres pueden cambiar según idioma, licenciamiento, roles y despliegue del servicio. **Para cada escritura usa una sola modalidad.** Si la ruta por script conserva IDs, marcas o respaldos, no intercales cambios de la ruta visual sin reconciliar el estado; completa la limpieza con el mismo flujo. “Parcial” y “Simulación” no reproducen todos los efectos del comando; se indican sus límites.

### Paso 1 — Inspeccionar Backup (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Configuración → Microsoft 365 Backup → Setup / configuración.
- **En pantalla:** Revisa si está habilitado, qué servicios cubre y estado de las políticas. No actives ni crees políticas de pago.
- **Evidencia:** Estado de Backup y requisitos visibles.
- [Documentación oficial: Configuración de Backup](https://learn.microsoft.com/en-us/microsoft-365/syntex/backup/backup-setup).

### Paso 2 — Identificar facturación (Lectura)

- **Ruta:** [Microsoft 365 admin center](https://admin.cloud.microsoft/) → Facturación → Pay-as-you-go → Políticas de facturación.
- **En pantalla:** Revisa la relación entre Backup y política de facturación; en tenants existentes puede aparecer en Configuración inicial > Pay-as-you-go. Detente antes de conectar facturación.
- **Evidencia:** Identificación de requisito comercial, sin contratar.
- [Documentación oficial: Facturación Pay-as-you-go](https://learn.microsoft.com/en-us/microsoft-365/commerce/pay-as-you-go-setup-billing-node).

### Paso 3 — Crear copia local gráfica (Simulación)

- **Ruta:** Explorador / simulador local → Explorador → Carpeta temporal exclusiva → Produccion y Backup.
- **En pantalla:** En una carpeta de prueba crea ambas subcarpetas y los dos TXT ficticios con los valores del paso; copia los archivos de Produccion a Backup.
- **Evidencia:** Dos copias iniciales iguales; no es Microsoft 365 Backup.
- [Documentación oficial: Configuración de Backup](https://learn.microsoft.com/en-us/microsoft-365/syntex/backup/backup-setup).

### Paso 4 — Simular incidente local (Simulación)

- **Ruta:** Explorador / simulador local → Explorador → Produccion → Finanzas.txt e Inventario.txt.
- **En pantalla:** Edita solamente las copias de Produccion según los valores del script; no edites Backup. Usa Bloc de notas.
- **Evidencia:** Archivo financiero sobrescrito, inventario actualizado.
- [Documentación oficial: Configuración de Backup](https://learn.microsoft.com/en-us/microsoft-365/syntex/backup/backup-setup).

### Paso 5 — Restaurar selectivamente (Simulación)

- **Ruta:** Explorador / simulador local → Explorador → Backup → Finanzas.txt → Copiar a Produccion.
- **En pantalla:** Reemplaza únicamente Finanzas.txt dentro de la simulación dedicada; conserva el Inventario.txt actualizado.
- **Evidencia:** Documento financiero restaurado; inventario sin cambios.
- [Documentación oficial: Configuración de Backup](https://learn.microsoft.com/en-us/microsoft-365/syntex/backup/backup-setup).

### Paso 6 — Validar contenido (Parcial)

- **Ruta:** Explorador / simulador local → Explorador → Produccion y Backup → Abrir archivos.
- **En pantalla:** Compara el texto y propiedades de los documentos simulados; para verificar SHA-256 exacto usa Get-FileHash.
- **Evidencia:** Valores esperados conservados; comparación visual no certifica hash.
- [Documentación oficial: Configuración de Backup](https://learn.microsoft.com/en-us/microsoft-365/syntex/backup/backup-setup).

### Paso 7 — Repetir simulación (Simulación)

- **Ruta:** Explorador / simulador local → Explorador → Nueva carpeta temporal → Nuevo ejercicio.
- **En pantalla:** Crea un directorio independiente para repetir el ejercicio en otra clase; nunca restaures archivos reales. Script automatiza el ciclo y la validación.
- **Evidencia:** Repetición segura y sin habilitar servicio de pago.
- [Documentación oficial: Configuración de Backup](https://learn.microsoft.com/en-us/microsoft-365/syntex/backup/backup-setup).
