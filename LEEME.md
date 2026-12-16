# Diésel EEBOL – App de control de diésel (versión de prueba)

App Android (Flutter) para que Harold registre cada carga de diésel con foto del
contador, cierre el día y comparta el reporte en PDF por WhatsApp.
Funciona **sin internet**; todo se guarda en el teléfono (SQLite).

## Pantallas
1. **Splash** – EEBOL · Control de diésel.
2. **Inicio** – saldo del lote, cargas de hoy, botones Registrar carga / Reporte diario / Registrar nuevo lote.
3. **Registrar carga** – equipo (lista), litros, foto del contador (cámara). Fecha y hora automáticas.
4. **Registrar nuevo lote** – litros recibidos, fecha de recepción, recibido por, observaciones.
5. **Reporte diario** – cargas del día pendiente (tocar una para ver foto, corregir o eliminar), cierre definitivo con PDF, y reportes cerrados del lote con Ver PDF / Compartir.
6. **Consumo por equipo** – total de litros por equipo en el lote actual.

## Reglas principales
- Un solo lote a la vez; cada carga se resta del lote. Al registrar un lote nuevo todo se reinicia (saldo y numeración RDD-001).
- Antes de registrar un lote nuevo hay que cerrar los días pendientes.
- Reporte: `REC26-001_RDD-003_14-12-2026.pdf`. Se cierra el día pendiente más antiguo primero.
- El cierre es definitivo: primero se genera el PDF; solo si sale bien se asigna el número y se bloquean las cargas (en una sola transacción). Las cargas cerradas quedan bloqueadas también en la base de datos.
- Si un día ya se cerró, no se pueden agregar más cargas en esa fecha.

## Cómo obtener el APK

### Opción A – GitHub (sin instalar nada en la PC)
1. Crear un repositorio **privado** en GitHub y subir esta carpeta completa (incluida la carpeta oculta `.github`).
2. En el repositorio, ir a **Actions** → **Compilar APK**. Se ejecuta solo al subir los archivos (o con **Run workflow**).
3. Cuando termine (unos 10 minutos), abrir la ejecución y descargar **diesel-eebol-apk** (un .zip con el APK).

### Opción B – En una PC con Flutter y Android Studio
- Windows: doble clic en `compilar_apk.bat` (requiere Git for Windows).
- Linux/Mac: `bash compilar_apk.sh`
- El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.

Está configurado para Flutter **3.24.5** (el mismo que usa la Opción A).

## Instalar en el teléfono de Harold
1. Pasar el APK al teléfono (WhatsApp, cable o Drive).
2. Abrirlo y permitir “Instalar apps de origen desconocido” cuando Android lo pida.
3. Primer uso: **Registrar nuevo lote** con los 30.000 L del lote actual (quedará como REC26-001).

## Importante
- **No desinstalar la app**: se borrarían todos los registros. Para actualizar, instalar el APK nuevo encima.
  La carpeta `tool/firma_app.keystore` es la firma fija de la app: no la borres, o los APK nuevos no se podrán instalar encima del anterior.
- Los PDF enviados por WhatsApp son el respaldo de la información.
- La fecha y hora salen del reloj del teléfono.
