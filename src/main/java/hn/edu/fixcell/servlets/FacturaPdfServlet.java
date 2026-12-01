package hn.edu.fixcell.servlets;

import hn.edu.fixcell.conexion.ConexionDB;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.io.InputStream;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import net.sf.jasperreports.engine.JRException;
import net.sf.jasperreports.engine.JasperFillManager;
import net.sf.jasperreports.engine.JasperReport;
import net.sf.jasperreports.engine.util.JRLoader;
import net.sf.jasperreports.engine.data.JRMapCollectionDataSource;
import net.sf.jasperreports.engine.JasperExportManager;

public class FacturaPdfServlet extends HttpServlet {
    private transient JasperReport plantilla;

    private synchronized JasperReport obtenerPlantilla() throws ServletException {
        if (plantilla != null) return plantilla;
        try (InputStream fuente = getClass().getResourceAsStream("/informes/factura.jasper")) {
            if (fuente == null) throw new ServletException("Falta la plantilla de factura.");
            plantilla = (JasperReport) JRLoader.loadObject(fuente);
            return plantilla;
        } catch (IOException | JRException e) {
            throw new ServletException("No se pudo cargar la plantilla de factura.", e);
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws IOException, ServletException {
        response.setHeader("Cache-Control", "no-store");
        var sesion = request.getSession(false);
        if (sesion == null || sesion.getAttribute("idAdministrador") == null) {
            response.sendRedirect(request.getContextPath() + "/Login.jsp");
            return;
        }
        String numero = request.getParameter("numero");
        if (numero == null || numero.isBlank() || numero.length() > 50) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }

        String sqlFactura = """
                SELECT f.IdOrden, f.NumeroFactura, f.FechaEmision, f.Subtotal, f.Total,
                       o.NumeroOrden, o.Marca, o.Modelo, o.TipoOrden, o.FormaPago,
                       c.Nombre AS Cliente, c.DNI, c.Telefono
                FROM FACTURAS f
                JOIN ORDENES o ON o.IdOrden = f.IdOrden
                JOIN CLIENTES c ON c.IdCliente = o.IdCliente
                WHERE f.NumeroFactura = ?
                """;
        String sqlLineas = """
                SELECT Descripcion, Cantidad, PrecioUnitario, Subtotal
                FROM DETALLE_PRESUPUESTO
                WHERE IdOrden = ? AND Autorizado = 1
                ORDER BY IdDetallePresupuesto
                """;
        Map<String, Object> datos = new HashMap<>();
        List<Map<String, ?>> lineas = new ArrayList<>();
        try (Connection con = ConexionDB.getConexion();
             PreparedStatement factura = con.prepareStatement(sqlFactura);
             PreparedStatement conceptos = con.prepareStatement(sqlLineas)) {
            factura.setString(1, numero.trim());
            try (ResultSet fila = factura.executeQuery()) {
                if (!fila.next()) {
                    response.sendError(HttpServletResponse.SC_NOT_FOUND);
                    return;
                }
                datos.put("Numero", fila.getString("NumeroFactura"));
                datos.put("Fecha", fila.getTimestamp("FechaEmision").toLocalDateTime()
                        .format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm")));
                datos.put("Orden", fila.getString("NumeroOrden"));
                datos.put("Cliente", fila.getString("Cliente"));
                datos.put("Contacto", "DNI: " + fila.getString("DNI") + "    Tel.: " + fila.getString("Telefono"));
                datos.put("Equipo", fila.getString("Marca") + " " + fila.getString("Modelo"));
                datos.put("Pago", "GARANTIA".equals(fila.getString("TipoOrden"))
                        ? "Cargo a garantía" : fila.getString("FormaPago"));
                datos.put("Subtotal", fila.getBigDecimal("Subtotal"));
                datos.put("Total", fila.getBigDecimal("Total"));
                conceptos.setInt(1, fila.getInt("IdOrden"));
            }
            try (ResultSet filas = conceptos.executeQuery()) {
                while (filas.next()) {
                    lineas.add(Map.of("Descripcion", filas.getString("Descripcion"),
                            "Cantidad", filas.getBigDecimal("Cantidad"),
                            "Precio", filas.getBigDecimal("PrecioUnitario"),
                            "Importe", filas.getBigDecimal("Subtotal")));
                }
            }
        } catch (SQLException e) {
            throw new ServletException("No se pudo consultar la factura.", e);
        }
        if (lineas.isEmpty()) lineas.add(Map.of("Descripcion", "Sin conceptos autorizados"));
        datos.put("REPORT_LOCALE", Locale.US);
        try {
            byte[] pdf = JasperExportManager.exportReportToPdf(
                    JasperFillManager.fillReport(obtenerPlantilla(), datos, new JRMapCollectionDataSource(lineas)));
            String nombre = datos.get("Numero").toString().replaceAll("[^A-Za-z0-9_-]", "_");
            response.setContentType("application/pdf");
            response.setHeader("Content-Disposition", "inline; filename=\"" + nombre + ".pdf\"");
            response.setContentLength(pdf.length);
            response.getOutputStream().write(pdf);
        } catch (JRException e) {
            throw new ServletException("No se pudo generar el PDF de la factura.", e);
        }
    }
}
