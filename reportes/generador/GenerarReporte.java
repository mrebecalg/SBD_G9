/*
 * Genera el PDF de un reporte de Jaspersoft (.jrxml) con los datos de Supabase.
 *
 * Lo usa el backend (backend/modulo1/reportes_pdf.py), pero también se puede
 * correr a mano desde reportes/generador:
 *
 *   java -cp "lib/*" GenerarReporte.java ../R1_resumen_institucional_visitas.jrxml salida.pdf P_ESTADO=Zulia
 *
 * Argumentos:
 *   1. ruta del .jrxml
 *   2. archivo PDF de salida, o "-" para escribir el PDF por la salida estándar
 *   3. parámetros opcionales NOMBRE=valor (fechas como 2026-12-31, booleanos true/false).
 *      Un parámetro vacío o que no se manda usa el valor por defecto del reporte.
 *
 * La conexión sale de las variables DB_HOST, DB_PORT, DB_NAME, DB_USER y
 * DB_PASSWORD (las mismas de backend/.env). Solo lee: la conexión es de solo lectura.
 *
 * Para no recompilar el .jrxml en cada descarga, el .jasper compilado se guarda
 * en reportes/generador/.cache y se vuelve a compilar solo si el .jrxml cambió.
 */
import java.io.OutputStream;
import java.math.BigDecimal;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.util.HashMap;
import java.util.Map;

import net.sf.jasperreports.engine.JRParameter;
import net.sf.jasperreports.engine.JasperCompileManager;
import net.sf.jasperreports.engine.JasperExportManager;
import net.sf.jasperreports.engine.JasperFillManager;
import net.sf.jasperreports.engine.JasperPrint;
import net.sf.jasperreports.engine.JasperReport;
import net.sf.jasperreports.engine.util.JRLoader;

public class GenerarReporte {

    public static void main(String[] args) throws Exception {
        if (args.length < 2) {
            System.err.println("Uso: GenerarReporte <archivo.jrxml> <salida.pdf|-> [P_NOMBRE=valor ...]");
            System.exit(2);
        }
        Path jrxml = Path.of(args[0]).toAbsolutePath();
        JasperReport reporte = compilarConCache(jrxml);

        Map<String, Object> parametros = new HashMap<>();
        for (int i = 2; i < args.length; i++) {
            int igual = args[i].indexOf('=');
            if (igual < 1) {
                throw new IllegalArgumentException("Parámetro mal escrito (se espera NOMBRE=valor): " + args[i]);
            }
            String nombre = args[i].substring(0, igual);
            String valor = args[i].substring(igual + 1).trim();
            if (!valor.isEmpty()) {
                parametros.put(nombre, convertir(reporte, nombre, valor));
            }
        }

        String url = "jdbc:postgresql://" + entorno("DB_HOST") + ":" + entorno("DB_PORT") + "/" + entorno("DB_NAME")
                + "?sslmode=require&prepareThreshold=0";
        JasperPrint impreso;
        try (Connection conexion = DriverManager.getConnection(url, entorno("DB_USER"), entorno("DB_PASSWORD"))) {
            conexion.setReadOnly(true);
            impreso = JasperFillManager.fillReport(reporte, parametros, conexion);
        }

        if (args[1].equals("-")) {
            OutputStream salida = System.out;
            JasperExportManager.exportReportToPdfStream(impreso, salida);
            salida.flush();
        } else {
            JasperExportManager.exportReportToPdfFile(impreso, args[1]);
            System.err.println("PDF generado: " + args[1] + " (" + impreso.getPages().size() + " páginas)");
        }
    }

    /** Compila el .jrxml, o reutiliza el .jasper guardado si el .jrxml no cambió. */
    private static JasperReport compilarConCache(Path jrxml) throws Exception {
        Path carpetaCache = Path.of(System.getProperty("user.dir"), ".cache");
        Files.createDirectories(carpetaCache);
        String nombre = jrxml.getFileName().toString().replaceFirst("\\.jrxml$", "");
        Path jasper = carpetaCache.resolve(nombre + ".jasper");
        if (Files.exists(jasper)
                && Files.getLastModifiedTime(jasper).compareTo(Files.getLastModifiedTime(jrxml)) >= 0) {
            return (JasperReport) JRLoader.loadObject(jasper.toFile());
        }
        JasperCompileManager.compileReportToFile(jrxml.toString(), jasper.toString());
        return (JasperReport) JRLoader.loadObject(jasper.toFile());
    }

    /** Convierte el texto al tipo que declara el parámetro en el .jrxml. */
    private static Object convertir(JasperReport reporte, String nombre, String valor) {
        Class<?> tipo = null;
        for (JRParameter p : reporte.getParameters()) {
            if (!p.isSystemDefined() && p.getName().equals(nombre)) {
                tipo = p.getValueClass();
            }
        }
        if (tipo == null) {
            throw new IllegalArgumentException("El reporte no tiene el parámetro " + nombre);
        }
        if (tipo == java.sql.Date.class || tipo == java.util.Date.class) return java.sql.Date.valueOf(valor);
        if (tipo == Boolean.class) return Boolean.valueOf(valor);
        if (tipo == Integer.class) return Integer.valueOf(valor);
        if (tipo == Long.class) return Long.valueOf(valor);
        if (tipo == BigDecimal.class) return new BigDecimal(valor);
        return valor;
    }

    private static String entorno(String nombre) {
        String valor = System.getenv(nombre);
        if (valor == null || valor.isBlank()) {
            throw new IllegalStateException("Falta la variable de entorno " + nombre + " (ver backend/.env)");
        }
        return valor;
    }
}
