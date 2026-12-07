# Reportes en Jaspersoft Studio

Probado con **Jaspersoft Studio 7.0.6** (el que está en
`Downloads\js-studiocomm_7.0.6_windows_x86_64`). Los `.jrxml` usan el formato
de JasperReports 7, así que no abren en Studio 6.x.

| Archivo | Reporte de la planificación |
|---|---|
| `R1_resumen_institucional_visitas.jrxml` | Reporte 1: Resumen institucional de visitas |
| `R3_incidencias_activas_por_zona.jrxml` | Reporte 3: Incidencias activas por zona |
| `R5_evaluaciones_y_calificaciones.jrxml` | Reporte 5: Evaluaciones y calificaciones |

## 1. Crear la conexión a Supabase (una sola vez)

Jaspersoft ya trae el driver de PostgreSQL (`postgresql-42.7.3.jar`), así que no
hay que descargar nada.

1. Abre Jaspersoft Studio.
2. En el panel **Repository Explorer** (a la izquierda), clic derecho en
   **Data Adapters** → **Create Data Adapter**.
3. Elige **Database JDBC Connection** → **Next**.
4. Llena los campos con los mismos datos de `backend/.env`:

   | Campo | Valor |
   |---|---|
   | Name | `Supabase_SBD_G9` (tiene que llamarse así: el `.jrxml` lo busca por ese nombre) |
   | JDBC Driver | `org.postgresql.Driver` (elígelo de la lista: "PostgreSQL") |
   | JDBC Url | `jdbc:postgresql://DB_HOST:DB_PORT/DB_NAME?sslmode=require&prepareThreshold=0` |
   | Username | el valor de `DB_USER` (por ejemplo `postgres.xxxxxxxx`) |
   | Password | el valor de `DB_PASSWORD` |

   Con el Supabase real del grupo la URL queda así:
   `jdbc:postgresql://aws-0-us-west-2.pooler.supabase.com:6543/postgres?sslmode=require&prepareThreshold=0`

   `prepareThreshold=0` es necesario porque el puerto 6543 de Supabase
   (transaction pooler) no acepta los "prepared statements" que el driver usa
   por defecto. Es lo mismo que `prepare_threshold=None` en el backend.
5. Pulsa **Test**. Debe decir *Successful*. Luego **Finish**.

Cuando tengamos el Supabase final, cambia solo la URL, el usuario y la clave de
este adaptador (doble clic sobre él). Los reportes no se tocan.

## 2. Abrir el reporte

1. **File → Open File…** y elige `reportes/R1_resumen_institucional_visitas.jrxml`
   (o cópialo a `JaspersoftWorkspace\MyReports`).
2. Ve a la pestaña **Preview** (abajo del diseño). Arriba a la izquierda
   hay un combo con el adaptador: verifica que diga `Supabase_SBD_G9`.
3. Pulsa el botón verde de ejecutar. Pide los parámetros:
   - `P_DESDE` / `P_HASTA`: período (por defecto, del 1 de enero a hoy).
   - `P_ESTADO` / `P_MUNICIPIO`: el ámbito de la institución. Vacíos = todo el país.
4. Para el PDF: en Preview, botón de exportar (el disquete) → **Export to PDF**.

## 3. Qué muestra el Reporte 1

Para cada hito del ámbito, agrupado por estado y municipio:

- **Recorridos** iniciados en el período: los que van directo al hito y los de
  una ruta que incluye ese hito (`ruta_incluye`).
- **Completados** y el porcentaje que representan.
- **Credenciales** canjeadas con fecha de visita en el período, las
  **personas** que entraron con ellas (`numero_beneficiarios`) y el **monto**.

Cada municipio cierra con su total, y al final van los totales del período.
Los hitos sin visitas salen en 0, así la institución ve también lo que no se
está visitando.

Tablas que usa: `hito_turistico`, `recorrido`, `ruta_incluye` y `credencial`.
Si `recorrido` o `credencial` están vacías, el reporte sale igual, con ceros.

## 4. Qué muestra el Reporte 3

Las incidencias **vigentes** (todas menos las resueltas: activas, por verificar
y vencidas), agrupadas por estado y municipio, con la parroquia, el lugar
afectado (hito o vía), la descripción, la severidad en color, el estado del
proceso, la fecha de detección, la fecha límite (con la prórroga si la hay) y
los días de atraso. Al final cuenta cuántas hay de cada severidad y cuántas ya
pasaron su fecha límite.

Parámetros opcionales: `P_ESTADO`, `P_MUNICIPIO`, `P_SEVERIDAD` (`bajo`,
`medio` o `crítico`; basta el comienzo, sin tildes) y la casilla
`P_INCLUIR_RESUELTAS` para ver también las resueltas.

La tabla `via` no tiene estado, municipio ni parroquia. Por eso una incidencia
sobre una vía se ubica en la parroquia de un hito cercano a alguna parada de
esa vía (`parada` → `parada_cercana_hito`) y, si no tiene paradas, en el
municipio de origen de una ruta que la recorre (`ruta_recorre_via`). Si no hay
ninguna de las dos, sale en "Sin zona asignada".

## 5. Qué muestra el Reporte 5

Un bloque por cada ruta u hito evaluado, ordenados de mejor a peor
calificación. En el encabezado de cada bloque van las estrellas del promedio,
el promedio de calificación, cuántas reseñas tiene, el promedio de seguridad
percibida (y su porcentaje) y cuántas reseñas son de recorridos verificados.
Debajo, cada reseña con su fecha, el visitante (nombre e inicial del
apellido), sus estrellas, su seguridad, si está verificada y la opinión. Al
final, el promedio general y la seguridad percibida general.

Parámetros opcionales: `P_TIPO` (`ruta` o `hito`), `P_NOMBRE` (parte del
nombre de la ruta o el hito, para ver uno específico) y `P_ESTADO`.

Las estrellas usan la fuente DejaVu Sans, que ya viene con Jaspersoft; con la
fuente por defecto el PDF las deja en blanco.

En todos los reportes los filtros de texto no distinguen mayúsculas ni tildes
y basta escribir una parte del nombre.

## 6. Descargar los reportes desde la app

La pantalla **Reportes** de la app tiene la sección *Reportes en PDF*: cada
reporte con sus filtros y el botón **Descargar PDF**. El PDF sale del mismo
`.jrxml`, así que es igual al que se ve en Jaspersoft Studio.

Cómo funciona: el backend (`backend/modulo1/reportes_pdf.py`) llama a
`reportes/generador/GenerarReporte.java` con los filtros, y este usa
JasperReports 7 para llenar el reporte con los datos de Supabase (las mismas
variables `DB_*` de `backend/.env`) y devolver el PDF.

Quién puede descargar cada uno: R1 y R3 solo la institución; R5 cualquier
usuario con sesión.

### Preparar la máquina (una sola vez)

1. Tener **Java 17 o más nuevo** (`java -version` en una terminal). Si no está,
   instalar el JDK de https://adoptium.net
2. Descargar las librerías de JasperReports (unos 21 MB, quedan en
   `reportes/generador/lib`, que no se sube a git):

   ```powershell
   powershell -ExecutionPolicy Bypass -File reportes\generador\descargar_librerias.ps1
   ```

   En Mac o Linux: `bash reportes/generador/descargar_librerias.sh`

3. Arrancar el backend como siempre. Cada PDF tarda unos 5 segundos.

### Agregar otro reporte

1. Guardar el `.jrxml` en `reportes/` (Jaspersoft 7, adaptador `Supabase_SBD_G9`).
2. Añadir una entrada en `REPORTES_PDF` de `backend/modulo1/reportes_pdf.py`
   con el título, el archivo, los roles y los filtros (los nombres de los
   filtros tienen que ser los mismos parámetros del `.jrxml`).

La pantalla lo muestra sola, no hay que tocar el front.
