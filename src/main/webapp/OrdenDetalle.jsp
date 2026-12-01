<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.math.BigDecimal"%>
<%!
    private String html(String value) {
        if (value == null) return "";
        return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("\'", "&#39;");
    }
%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }
    request.setCharacterEncoding("UTF-8");
    String numero = request.getParameter("numero");
    if (numero == null || numero.trim().isEmpty()) {
        response.sendRedirect("Ordenes.jsp");
        return;
    }
    String mensaje = "";
    String tipoMensaje = "";
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String accion = request.getParameter("accion");
        try (Connection conEstado = hn.edu.fixcell.conexion.ConexionDB.getConexion();
             PreparedStatement psEstado = conEstado.prepareStatement("SELECT EstadoOrden FROM ORDENES WHERE NumeroOrden = ?")) {
            psEstado.setString(1, numero.trim());
            try (ResultSet rsEstado = psEstado.executeQuery()) {
                if (rsEstado.next() && "ENTREGADO".equals(rsEstado.getString("EstadoOrden")) && !"cerrarOrden".equals(accion)) {
                    accion = null;
                    mensaje = "La orden ya fue entregada. No se permiten modificaciones.";
                    tipoMensaje = "error";
                }
            }
        } catch (SQLException exEstado) { System.err.println("Error al verificar estado de orden: " + exEstado.getMessage()); }
        if ("diagnostico".equals(accion)) {
            String diagnostico = request.getParameter("diagnosticoPreliminar");
            try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                 PreparedStatement ps = con.prepareStatement("UPDATE ORDENES SET DiagnosticoPreliminar = ? WHERE NumeroOrden = ?")) {
                ps.setString(1, diagnostico == null || diagnostico.trim().isEmpty() ? null : diagnostico.trim());
                ps.setString(2, numero.trim());
                int actualizado = ps.executeUpdate();
                mensaje = actualizado > 0 ? "Diagnóstico preliminar guardado correctamente." : "No se encontró la orden.";
                tipoMensaje = actualizado > 0 ? "success" : "error";
            } catch (SQLException e) {
                mensaje = "No se pudo guardar el diagnóstico preliminar.";
                tipoMensaje = "error";
                System.err.println("Error al guardar diagnóstico: " + e.getMessage());
            }
        } else if ("concepto".equals(accion)) {
            try {
                int idProducto = Integer.parseInt(request.getParameter("idProducto"));
                String tipoConcepto = request.getParameter("tipoConcepto");
                String descripcion = request.getParameter("descripcionConcepto");
                BigDecimal cantidad = new BigDecimal(request.getParameter("cantidad"));
                BigDecimal precio = new BigDecimal(request.getParameter("precioUnitario"));
                if ("REPUESTO".equals(tipoConcepto) && idProducto > 0) {
                    try (Connection conProducto = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                         PreparedStatement psProducto = conProducto.prepareStatement("SELECT Nombre, PrecioVenta FROM PRODUCTOS WHERE IdProducto = ? AND Estado = 1")) {
                        psProducto.setInt(1, idProducto);
                        try (ResultSet rsProducto = psProducto.executeQuery()) {
                            if (!rsProducto.next()) throw new IllegalArgumentException("El producto seleccionado no está disponible.");
                            precio = rsProducto.getBigDecimal("PrecioVenta");
                            descripcion = rsProducto.getString("Nombre");
                        }
                    }
                }
                BigDecimal subtotal = cantidad.multiply(precio).setScale(2, java.math.RoundingMode.HALF_UP);
                if (descripcion == null || descripcion.trim().isEmpty() || cantidad.compareTo(BigDecimal.ZERO) <= 0 || precio.compareTo(BigDecimal.ZERO) < 0
                    || !Arrays.asList("REPUESTO", "MANO_OBRA", "OTRO").contains(tipoConcepto)) {
                    throw new IllegalArgumentException("Datos de presupuesto inválidos.");
                }
                try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                     PreparedStatement ps = con.prepareStatement("INSERT INTO DETALLE_PRESUPUESTO (IdOrden, IdProducto, TipoConcepto, Descripcion, Cantidad, PrecioUnitario, Subtotal, Autorizado) SELECT IdOrden, ?, ?, ?, ?, ?, ?, 0 FROM ORDENES WHERE NumeroOrden = ?")) {
                    if (idProducto <= 0) ps.setNull(1, Types.INTEGER); else ps.setInt(1, idProducto);
                    ps.setString(2, tipoConcepto);
                    ps.setString(3, descripcion.trim());
                    ps.setBigDecimal(4, cantidad);
                    ps.setBigDecimal(5, precio);
                    ps.setBigDecimal(6, subtotal);
                    ps.setString(7, numero.trim());
                    if (ps.executeUpdate() > 0) {
                        mensaje = "Concepto agregado al presupuesto.";
                        tipoMensaje = "success";
                    } else {
                        mensaje = "No se encontró la orden para agregar el concepto.";
                        tipoMensaje = "error";
                    }
                }
            } catch (Exception e) {
                mensaje = "No se pudo agregar el concepto. Verifica los datos ingresados.";
                tipoMensaje = "error";
                System.err.println("Error al agregar concepto al presupuesto: " + e.getMessage());
            }
        } else if ("consumirRepuesto".equals(accion)) {
            Connection con = null;
            try {
                int idDetalle = Integer.parseInt(request.getParameter("idDetalle"));
                int idAdministrador = Integer.parseInt(String.valueOf(session.getAttribute("idAdministrador")));
                con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                con.setAutoCommit(false);
                con.setTransactionIsolation(Connection.TRANSACTION_SERIALIZABLE);
                int idProducto = 0;
                int cantidad = 0;
                String descripcion = "";
                boolean autorizado = false;
                String tipoConcepto = "";
                try (PreparedStatement ps = con.prepareStatement("SELECT d.IdProducto, d.TipoConcepto, d.Autorizado, d.Cantidad, d.Descripcion FROM DETALLE_PRESUPUESTO d WITH (UPDLOCK, HOLDLOCK) INNER JOIN ORDENES o ON d.IdOrden = o.IdOrden WHERE d.IdDetallePresupuesto = ? AND o.NumeroOrden = ?")) {
                    ps.setInt(1, idDetalle);
                    ps.setString(2, numero.trim());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new SQLException("No se encontró el concepto en esta orden.");
                        if (rs.getObject("IdProducto") == null) throw new SQLException("Este concepto no tiene producto vinculado al inventario.");
                        idProducto = rs.getInt("IdProducto");
                        tipoConcepto = rs.getString("TipoConcepto");
                        autorizado = rs.getBoolean("Autorizado");
                        BigDecimal cantidadDecimal = rs.getBigDecimal("Cantidad");
                        if (cantidadDecimal.stripTrailingZeros().scale() > 0) throw new SQLException("La cantidad de repuestos debe ser un número entero.");
                        cantidad = cantidadDecimal.intValueExact();
                        descripcion = rs.getString("Descripcion");
                    }
                }
                if (!"REPUESTO".equals(tipoConcepto)) throw new SQLException("Solo los conceptos de tipo REPUESTO pueden descontarse del inventario.");
                if (!autorizado) throw new SQLException("El concepto debe estar autorizado antes de consumir inventario.");
                String referencia = "DP-" + idDetalle;
                try (PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM MOVIMIENTOS_INVENTARIO WITH (UPDLOCK, HOLDLOCK) WHERE Referencia = ? AND TipoMovimiento = 'SALIDA'")) {
                    ps.setString(1, referencia);
                    try (ResultSet rs = ps.executeQuery()) { rs.next(); if (rs.getInt(1) > 0) throw new SQLException("Este repuesto ya fue descontado anteriormente."); }
                }
                int stockActual;
                try (PreparedStatement ps = con.prepareStatement("SELECT Stock FROM PRODUCTOS WITH (UPDLOCK, HOLDLOCK) WHERE IdProducto = ? AND Estado = 1")) {
                    ps.setInt(1, idProducto);
                    try (ResultSet rs = ps.executeQuery()) { if (!rs.next()) throw new SQLException("El producto no existe o está inactivo."); stockActual = rs.getInt("Stock"); }
                }
                if (stockActual < cantidad) throw new SQLException("Stock insuficiente. Disponible: " + stockActual + ". Requerido: " + cantidad + ".");
                try (PreparedStatement ps = con.prepareStatement("UPDATE PRODUCTOS SET Stock = Stock - ? WHERE IdProducto = ? AND Stock >= ?")) {
                    ps.setInt(1, cantidad); ps.setInt(2, idProducto); ps.setInt(3, cantidad);
                    if (ps.executeUpdate() != 1) throw new SQLException("No se pudo actualizar el stock. Verifica las existencias.");
                }
                try (PreparedStatement ps = con.prepareStatement("INSERT INTO MOVIMIENTOS_INVENTARIO (IdProducto, IdAdministrador, TipoMovimiento, Cantidad, Motivo, Referencia) VALUES (?, ?, 'SALIDA', ?, ?, ?)")) {
                    ps.setInt(1, idProducto); ps.setInt(2, idAdministrador); ps.setInt(3, cantidad);
                    ps.setString(4, "Repuesto utilizado en reparación " + numero.trim() + " - " + descripcion);
                    ps.setString(5, referencia);
                    ps.executeUpdate();
                }
                con.commit();
                mensaje = "Repuesto descontado del inventario correctamente.";
                tipoMensaje = "success";
            } catch (Exception e) {
                if (con != null) try { con.rollback(); } catch (SQLException ex) { System.err.println("Error al revertir consumo: " + ex.getMessage()); }
                mensaje = e.getMessage() == null ? "No se pudo descontar el repuesto." : e.getMessage();
                tipoMensaje = "error";
                System.err.println("Error al consumir repuesto: " + e.getMessage());
            } finally {
                if (con != null) try { con.close(); } catch (SQLException ex) { System.err.println("Error al restaurar conexión: " + ex.getMessage()); }
            }
        } else if ("reparacion".equals(accion)) {
            String diagnosticoFinal = request.getParameter("diagnosticoFinal");
            String trabajoRealizado = request.getParameter("trabajoRealizado");
            String observacionesFinales = request.getParameter("observacionesFinales");
            try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                 PreparedStatement ps = con.prepareStatement("UPDATE ORDENES SET DiagnosticoFinal = ?, TrabajoRealizado = ?, ObservacionesFinales = ? WHERE NumeroOrden = ?")) {
                ps.setString(1, diagnosticoFinal == null || diagnosticoFinal.trim().isEmpty() ? null : diagnosticoFinal.trim());
                ps.setString(2, trabajoRealizado == null || trabajoRealizado.trim().isEmpty() ? null : trabajoRealizado.trim());
                ps.setString(3, observacionesFinales == null || observacionesFinales.trim().isEmpty() ? null : observacionesFinales.trim());
                ps.setString(4, numero.trim());
                int actualizado = ps.executeUpdate();
                mensaje = actualizado > 0 ? "Registro de reparación guardado correctamente." : "No se encontró la orden.";
                tipoMensaje = actualizado > 0 ? "success" : "error";
            } catch (SQLException e) {
                mensaje = "No se pudo guardar el registro de reparación.";
                tipoMensaje = "error";
                System.err.println("Error al guardar reparación: " + e.getMessage());
            }
        } else if ("cerrarOrden".equals(accion)) {
            String formaPago = request.getParameter("formaPago");
            Connection con = null;
                try {
                    con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                    con.setAutoCommit(false);
                    con.setTransactionIsolation(Connection.TRANSACTION_SERIALIZABLE);
                    String estado = "";
                    int idOrdenDB = 0;
                    String diagnosticoFinalDB = "";
                    String trabajoRealizadoDB = "";
                    String tipoOrdenDB = "NORMAL";
                    try (PreparedStatement ps = con.prepareStatement("SELECT IdOrden, EstadoOrden, DiagnosticoFinal, TrabajoRealizado, TipoOrden FROM ORDENES WITH (UPDLOCK, HOLDLOCK) WHERE NumeroOrden = ?")) {
                        ps.setString(1, numero.trim());
                        try (ResultSet rs = ps.executeQuery()) {
                            if (!rs.next()) throw new SQLException("No se encontró la orden.");
                            idOrdenDB = rs.getInt("IdOrden");
                            estado = rs.getString("EstadoOrden");
                            diagnosticoFinalDB = rs.getString("DiagnosticoFinal");
                            trabajoRealizadoDB = rs.getString("TrabajoRealizado");
                            tipoOrdenDB = rs.getString("TipoOrden");
                        }
                    }
                    if ("GARANTIA".equals(tipoOrdenDB)) {
                        if (!"CARGO_GARANTIA".equals(formaPago)) throw new SQLException("Selecciona CARGO A GARANTÍA para cerrar esta orden.");
                    } else if (!Arrays.asList("EFECTIVO", "TRANSFERENCIA", "TARJETA").contains(formaPago)) {
                        throw new SQLException("Selecciona una forma de pago válida.");
                    }
                    if (!"RECIBIDO".equals(estado)) throw new SQLException("Esta orden ya fue entregada o no está disponible para cierre.");
                    if (diagnosticoFinalDB == null || diagnosticoFinalDB.trim().isEmpty()) throw new SQLException("Registra el diagnóstico final antes de entregar el equipo.");
                    if (trabajoRealizadoDB == null || trabajoRealizadoDB.trim().isEmpty()) throw new SQLException("Registra el trabajo realizado antes de entregar el equipo.");
                    int autorizados;
                    BigDecimal totalCobrar = BigDecimal.ZERO;
                    try (PreparedStatement ps = con.prepareStatement("SELECT COUNT(*), COALESCE(SUM(Subtotal), 0) FROM DETALLE_PRESUPUESTO WITH (UPDLOCK, HOLDLOCK) WHERE IdOrden = (SELECT IdOrden FROM ORDENES WHERE NumeroOrden = ?) AND Autorizado = 1")) {
                        ps.setString(1, numero.trim());
                        try (ResultSet rs = ps.executeQuery()) { rs.next(); autorizados = rs.getInt(1); totalCobrar = rs.getBigDecimal(2); }
                    }
                    if (autorizados == 0) throw new SQLException("La orden debe tener al menos un concepto autorizado.");
                    if (!"GARANTIA".equals(tipoOrdenDB) && totalCobrar.compareTo(BigDecimal.ZERO) <= 0) throw new SQLException("La orden debe tener conceptos autorizados con un total mayor que cero.");
                    if ("GARANTIA".equals(tipoOrdenDB)) totalCobrar = BigDecimal.ZERO;
                    int repuestosPendientes;
                    try (PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM DETALLE_PRESUPUESTO d WITH (UPDLOCK, HOLDLOCK) WHERE d.IdOrden = (SELECT IdOrden FROM ORDENES WHERE NumeroOrden = ?) AND d.Autorizado = 1 AND d.TipoConcepto = 'REPUESTO' AND (d.IdProducto IS NULL OR NOT EXISTS (SELECT 1 FROM MOVIMIENTOS_INVENTARIO m WITH (UPDLOCK, HOLDLOCK) WHERE m.Referencia = 'DP-' + CAST(d.IdDetallePresupuesto AS VARCHAR(20)) AND m.TipoMovimiento = 'SALIDA'))")) {
                        ps.setString(1, numero.trim());
                        try (ResultSet rs = ps.executeQuery()) { rs.next(); repuestosPendientes = rs.getInt(1); }
                    }
                    if (repuestosPendientes > 0) throw new SQLException("Hay repuestos autorizados pendientes de descontar del inventario.");
                    // Crear factura asociada a la orden dentro de la misma transacción de cierre.
                    try (PreparedStatement psExistente = con.prepareStatement("SELECT COUNT(*) FROM FACTURAS WITH (UPDLOCK, HOLDLOCK) WHERE IdOrden = ?")) {
                        psExistente.setInt(1, idOrdenDB);
                        try (ResultSet rs = psExistente.executeQuery()) {
                            rs.next();
                            if (rs.getInt(1) > 0) throw new SQLException("Esta orden ya tiene una factura registrada.");
                        }
                    }
                    int siguienteFactura = 1;
                    try (PreparedStatement psNumero = con.prepareStatement("SELECT COALESCE(MAX(IdFactura), 0) + 1 FROM FACTURAS WITH (UPDLOCK, HOLDLOCK)");
                         ResultSet rs = psNumero.executeQuery()) {
                        if (rs.next()) siguienteFactura = rs.getInt(1);
                    }
                    String numeroFactura = String.format(java.util.Locale.ROOT, "FAC-%06d", siguienteFactura);
                    try (PreparedStatement psFactura = con.prepareStatement("INSERT INTO FACTURAS (NumeroFactura, IdOrden, Subtotal, Total, FechaEmision) VALUES (?, ?, ?, ?, CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'Central America Standard Time' AS datetime))")) {
                        psFactura.setString(1, numeroFactura);
                        psFactura.setInt(2, idOrdenDB);
                        psFactura.setBigDecimal(3, totalCobrar.setScale(2, java.math.RoundingMode.HALF_UP));
                        psFactura.setBigDecimal(4, totalCobrar.setScale(2, java.math.RoundingMode.HALF_UP));
                        psFactura.executeUpdate();
                    }
                    try (PreparedStatement ps = con.prepareStatement("UPDATE ORDENES SET FormaPago = ?, TotalPagado = ?, FechaEntrega = CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'Central America Standard Time' AS datetime), EstadoOrden = 'ENTREGADO' WHERE NumeroOrden = ? AND EstadoOrden = 'RECIBIDO'")) {
                        if ("GARANTIA".equals(tipoOrdenDB)) ps.setNull(1, Types.VARCHAR); else ps.setString(1, formaPago);
                        ps.setBigDecimal(2, totalCobrar.setScale(2, java.math.RoundingMode.HALF_UP));
                        ps.setString(3, numero.trim());
                        if (ps.executeUpdate() != 1) throw new SQLException("No se pudo cerrar la orden. Actualiza la página e inténtalo de nuevo.");
                    }
                    con.commit();
                    mensaje = "Cobro registrado y equipo entregado correctamente.";
                    tipoMensaje = "success";
                } catch (Exception e) {
                    if (con != null) try { con.rollback(); } catch (SQLException ex) { System.err.println("Error al revertir cierre: " + ex.getMessage()); }
                    mensaje = e.getMessage() == null ? "No se pudo cerrar la orden." : e.getMessage();
                    tipoMensaje = "error";
                    System.err.println("Error al cerrar orden: " + e.getMessage());
                } finally {
                    if (con != null) try { con.close(); } catch (SQLException ex) { System.err.println("Error al restaurar conexión: " + ex.getMessage()); }
                }
        } else if ("autorizar".equals(accion)) {
            try {
                int idDetalle = Integer.parseInt(request.getParameter("idDetalle"));
                try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                     PreparedStatement ps = con.prepareStatement("UPDATE DETALLE_PRESUPUESTO SET Autorizado = 1 WHERE IdDetallePresupuesto = ? AND IdOrden = (SELECT IdOrden FROM ORDENES WHERE NumeroOrden = ?)") ) {
                    ps.setInt(1, idDetalle);
                    ps.setString(2, numero.trim());
                    int actualizado = ps.executeUpdate();
                    mensaje = actualizado > 0 ? "Concepto autorizado correctamente." : "No se encontró el concepto.";
                    tipoMensaje = actualizado > 0 ? "success" : "error";
                }
            } catch (Exception e) {
                mensaje = "No se pudo autorizar el concepto.";
                tipoMensaje = "error";
                System.err.println("Error al autorizar concepto: " + e.getMessage());
            }
        }
    }
    Map<String,String> datos = new HashMap<>();
    boolean encontrada = false;
    try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
         PreparedStatement ps = con.prepareStatement("SELECT o.NumeroOrden, o.FechaRecepcion, o.Marca, o.Modelo, o.IMEI, o.Color, o.ContrasenaDesbloqueo, o.EstadoFisico, o.AccesoriosRecibidos, o.ProblemaReportado, o.DiagnosticoPreliminar, o.DiagnosticoFinal, o.TrabajoRealizado, o.ObservacionesFinales, o.EstadoOrden, o.FechaEntrega, o.FormaPago, o.TotalPagado, o.TipoOrden, c.DNI, c.Nombre AS Cliente, c.Telefono, t.Nombre AS Tecnico FROM ORDENES o INNER JOIN CLIENTES c ON o.IdCliente = c.IdCliente INNER JOIN TECNICOS t ON o.IdTecnico = t.IdTecnico WHERE o.NumeroOrden = ?")) {
        ps.setString(1, numero.trim());
        try (ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                encontrada = true;
                String[] campos = {"NumeroOrden","FechaRecepcion","Marca","Modelo","IMEI","Color","ContrasenaDesbloqueo","EstadoFisico","AccesoriosRecibidos","ProblemaReportado","DiagnosticoPreliminar","DiagnosticoFinal","TrabajoRealizado","ObservacionesFinales","EstadoOrden","FechaEntrega","FormaPago","TotalPagado","TipoOrden","DNI","Cliente","Telefono","Tecnico"};
                for (String campo : campos) datos.put(campo, rs.getString(campo) == null ? "" : rs.getString(campo));
            }
        }
    } catch (SQLException e) {
        System.err.println("Error al cargar detalle de orden: " + e.getMessage());
    }
    List<Map<String,String>> conceptos = new ArrayList<>();
    List<Map<String,String>> productos = new ArrayList<>();
    BigDecimal totalPresupuesto = BigDecimal.ZERO;
    BigDecimal totalAutorizado = BigDecimal.ZERO;
    if (encontrada) {
        try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
             PreparedStatement ps = con.prepareStatement("SELECT d.IdDetallePresupuesto, d.TipoConcepto, d.Descripcion, d.Cantidad, d.PrecioUnitario, d.Subtotal, d.Autorizado, d.IdProducto, p.Nombre AS Producto, CASE WHEN EXISTS (SELECT 1 FROM MOVIMIENTOS_INVENTARIO m WHERE m.Referencia = 'DP-' + CAST(d.IdDetallePresupuesto AS VARCHAR(20)) AND m.TipoMovimiento = 'SALIDA') THEN 1 ELSE 0 END AS Consumido FROM DETALLE_PRESUPUESTO d LEFT JOIN PRODUCTOS p ON d.IdProducto = p.IdProducto INNER JOIN ORDENES o ON d.IdOrden = o.IdOrden WHERE o.NumeroOrden = ? ORDER BY d.IdDetallePresupuesto")) {
            ps.setString(1, numero.trim());
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String,String> c = new HashMap<>();
                    c.put("id", rs.getString("IdDetallePresupuesto"));
                    c.put("tipo", rs.getString("TipoConcepto")); c.put("descripcion", rs.getString("Descripcion"));
                    c.put("cantidad", rs.getString("Cantidad")); c.put("precio", rs.getString("PrecioUnitario"));
                    c.put("subtotal", rs.getString("Subtotal")); c.put("autorizado", rs.getBoolean("Autorizado") ? "1" : "0");
                    c.put("producto", rs.getString("Producto") == null ? "" : rs.getString("Producto")); c.put("idProducto", rs.getString("IdProducto") == null ? "" : rs.getString("IdProducto")); c.put("consumido", rs.getBoolean("Consumido") ? "1" : "0");
                    conceptos.add(c); totalPresupuesto = totalPresupuesto.add(rs.getBigDecimal("Subtotal")); if ("1".equals(c.get("autorizado"))) totalAutorizado = totalAutorizado.add(rs.getBigDecimal("Subtotal"));
                }
            }
        } catch (SQLException e) { System.err.println("Error al cargar presupuesto: " + e.getMessage()); }
        try (Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion();
             PreparedStatement ps = con.prepareStatement("SELECT IdProducto, Nombre, PrecioVenta FROM PRODUCTOS WHERE Estado = 1 ORDER BY Nombre");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) { Map<String,String> pr = new HashMap<>(); pr.put("id", rs.getString("IdProducto")); pr.put("nombre", rs.getString("Nombre")); pr.put("precio", rs.getBigDecimal("PrecioVenta").toPlainString()); productos.add(pr); }
        } catch (SQLException e) { System.err.println("Error al cargar productos para presupuesto: " + e.getMessage()); }
    }
    String diagActual = datos.getOrDefault("DiagnosticoPreliminar", "");
    boolean ordenEntregada = "ENTREGADO".equals(datos.get("EstadoOrden"));
%>
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>FIXCELL | Detalle de Orden</title>
<link rel="stylesheet" href="assets/app.css?v=sesion-3">
<script src="assets/app.js" defer></script>
</head><body class="page-order-detail">
<div class="layout"><aside class="sidebar">
        <jsp:include page="Menu.jsp" />
    </aside>
<main class="main"><header class="topbar"><div><div class="top-label">Administración</div><h1>Detalle de Orden</h1></div></header>
<% if (!mensaje.isEmpty()) { %><div class="notice <%= tipoMensaje %>"><%= mensaje %></div><% } %>
<% if (!encontrada) { %><div class="panel"><div class="panel-content">No se encontró la orden solicitada.</div></div><a class="btn btn-secondary" href="Ordenes.jsp">Volver a órdenes</a><% } else { %>
<div class="section-heading">RECEPCIÓN · <%= html(datos.get("NumeroOrden")) %></div>
<div class="panel"><div class="panel-header"><div class="panel-title">Datos del cliente y equipo</div></div><div class="panel-content"><div class="details">
<% String[][] campos = {{"CLIENTE", "Cliente"},{"DNI", "DNI"},{"Teléfono", "Telefono"},{"MARCA", "Marca"},{"MODELO", "Modelo"},{"IMEI", "IMEI"},{"COLOR", "Color"},{"CLAVE DE DESBLOQUEO", "ContrasenaDesbloqueo"},{"TÉCNICO ASIGNADO", "Tecnico"},{"FECHA DE RECEPCIÓN", "FechaRecepcion"},{"ESTADO", "EstadoOrden"},{"ACCESORIOS", "AccesoriosRecibidos"},{"ESTADO FÍSICO", "EstadoFisico"},{"PROBLEMA REPORTADO", "ProblemaReportado"}}; for(String[] c:campos){ %><div class="item"><div class="label"><%= c[0] %></div><div class="value"><%= html(datos.getOrDefault(c[1], "")) %></div></div><% } %>
</div></div></div>
<div class="panel"><div class="panel-header"><div class="panel-title">Diagnóstico preliminar</div></div><div class="panel-content"><form method="post" action="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(numero, "UTF-8") %>"><input type="hidden" name="accion" value="diagnostico"><div class="label">Análisis inicial del técnico</div><textarea name="diagnosticoPreliminar" maxlength="500" placeholder="Registrar observaciones y posibles causas del problema..."><%= html(diagActual) %></textarea><div class="actions"><button class="btn btn-primary" type="submit">Guardar diagnóstico</button></div></form></div></div>
<div class="panel"><div class="panel-header"><div class="panel-title">Registro de reparación</div><div class="label">Documentación del trabajo técnico</div></div><div class="panel-content">
<form method="post" action="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(numero, "UTF-8") %>"><input type="hidden" name="accion" value="reparacion">
<div class="repair-grid"><div><div class="label">Diagnóstico final</div><textarea name="diagnosticoFinal" maxlength="1000" placeholder="Causa confirmada de la falla..." style="min-height:110px"><%= html(datos.getOrDefault("DiagnosticoFinal", "")) %></textarea></div>
<div><div class="label">Trabajo realizado</div><textarea name="trabajoRealizado" maxlength="1000" placeholder="Procedimiento y reparación efectuada..." style="min-height:110px"><%= html(datos.getOrDefault("TrabajoRealizado", "")) %></textarea></div>
<div><div class="label">Observaciones finales</div><textarea name="observacionesFinales" maxlength="1000" placeholder="Observaciones adicionales..." style="min-height:110px"><%= html(datos.getOrDefault("ObservacionesFinales", "")) %></textarea></div></div>
<div class="actions"><button class="btn btn-primary" type="submit">Guardar registro de reparación</button></div></form></div></div>
<div class="panel"><div class="panel-header"><div class="panel-title">Presupuesto de reparación</div><div class="label">CONCEPTOS · <%= conceptos.size() %></div></div><div class="panel-content">
<form method="post" action="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(numero, "UTF-8") %>" class="budget-form"><input type="hidden" name="accion" value="concepto">
<div class="budget-grid"><div><div class="label">Tipo de concepto</div><select id="tipoConceptoPresupuesto" name="tipoConcepto" required><option value="REPUESTO">Repuesto</option><option value="MANO_OBRA">Mano de obra</option><option value="OTRO">Otro</option></select></div>
<div><div class="label">Producto (opcional)</div><select id="productoPresupuesto" name="idProducto"><option value="0">Sin producto vinculado</option><% for(Map<String,String> pr:productos){ %><option value="<%= pr.get("id") %>" data-nombre="<%= html(pr.get("nombre")) %>" data-precio="<%= html(pr.get("precio")) %>"><%= html(pr.get("nombre")) %></option><% } %></select></div>
<div><div class="label">Descripción</div><input id="descripcionConcepto" name="descripcionConcepto" maxlength="250" required placeholder="Descripción del repuesto o servicio"></div>
<div><div class="label">Cantidad</div><input name="cantidad" type="number" step="0.01" min="0.01" required placeholder="1"></div>
<div><div class="label">Precio unitario</div><input id="precioUnitario" name="precioUnitario" type="number" step="0.01" min="0" required placeholder="0.00"></div></div>
<div class="actions"><button class="btn btn-primary" type="submit">Agregar concepto</button></div></form>
<div class="table-container"><table class="budget-table"><thead><tr><th>Tipo</th><th>Descripción</th><th>Cant.</th><th>Precio</th><th>Subtotal</th><th>Estado</th><th>Inventario</th><th>Acción</th></tr></thead><tbody>
<% if(conceptos.isEmpty()){ %><tr><td colspan="8" class="empty-budget">No hay conceptos en el presupuesto.</td></tr><% } else { for(Map<String,String> c:conceptos){ %><tr><td><%= html(c.get("tipo")) %></td><td><%= html(c.get("descripcion")) %></td><td><%= html(c.get("cantidad")) %></td><td>L. <%= html(c.get("precio")) %></td><td>L. <%= html(c.get("subtotal")) %></td><td><span class="budget-state <%= "1".equals(c.get("autorizado")) ? "approved" : "pending" %>"><%= "1".equals(c.get("autorizado")) ? "AUTORIZADO" : "PENDIENTE" %></span></td><td><% if ("1".equals(c.get("consumido"))) { %><span class="approved-label">✓ Descontado</span><% } else if ("REPUESTO".equals(c.get("tipo")) && !c.get("idProducto").isEmpty() && "1".equals(c.get("autorizado"))) { %><form method="post" action="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(numero, "UTF-8") %>"><input type="hidden" name="accion" value="consumirRepuesto"><input type="hidden" name="idDetalle" value="<%= html(c.get("id")) %>"><button class="btn btn-small btn-consume" type="submit">Descontar stock</button></form><% } else if ("REPUESTO".equals(c.get("tipo"))) { %><span class="pending-label">No disponible</span><% } else { %><span class="pending-label">No aplica</span><% } %></td><td><% if (!"1".equals(c.get("autorizado"))) { %><form method="post" action="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(numero, "UTF-8") %>"><input type="hidden" name="accion" value="autorizar"><input type="hidden" name="idDetalle" value="<%= html(c.get("id")) %>"><button class="btn btn-small btn-approve" type="submit">Autorizar</button></form><% } else { %><span class="approved-label">✓ Confirmado</span><% } %></td></tr><% } } %>
</tbody></table></div><div class="budget-totals"><div class="budget-total">Total presupuesto <strong>L. <%= totalPresupuesto.setScale(2, java.math.RoundingMode.HALF_UP) %></strong></div><div class="budget-total authorized-total">Total autorizado <strong>L. <%= totalAutorizado.setScale(2, java.math.RoundingMode.HALF_UP) %></strong></div></div></div></div>
<% } %>
<div class="panel"><div class="panel-header"><div class="panel-title">Cobro y entrega</div><div class="label">Cierre de orden</div></div><div class="panel-content">
<% if ("ENTREGADO".equals(datos.get("EstadoOrden"))) { %>
<div class="delivery-summary"><div class="delivery-status">✓ Equipo entregado</div><div class="details"><div class="item"><div class="label">Fecha de entrega</div><div class="value"><%= html(datos.getOrDefault("FechaEntrega", "")) %></div></div><div class="item"><div class="label">Forma de pago</div><div class="value"><%= "GARANTIA".equals(datos.get("TipoOrden")) ? "Cargo a garantía" : html(datos.getOrDefault("FormaPago", "")) %></div></div><div class="item"><div class="label">Total pagado</div><div class="value">L. <%= html(datos.getOrDefault("TotalPagado", "0.00")) %></div></div></div><p class="delivery-note">Esta orden está cerrada. Los datos de reparación y presupuesto quedan en modo consulta.</p></div>
<% } else { %>
<% boolean ordenGarantia = "GARANTIA".equals(datos.get("TipoOrden")); BigDecimal montoFinal = ordenGarantia ? BigDecimal.ZERO : totalAutorizado; %>
<p class="delivery-note">Para entregar el equipo, guarda el diagnóstico final y el trabajo realizado. Confirma que todos los repuestos autorizados ya se descontaron del inventario. <% if (ordenGarantia) { %>Esta orden está cubierta por garantía y no genera cobro al cliente.<% } else { %>El cobro se realiza por el total autorizado, sin anticipos.<% } %></p><div class="delivery-total">Total a cobrar <strong>L. <%= montoFinal.setScale(2, java.math.RoundingMode.HALF_UP) %></strong></div>
<form method="post" action="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(numero, "UTF-8") %>" class="close-order-form"><input type="hidden" name="accion" value="cerrarOrden"><div><div class="label">Forma de pago</div><select name="formaPago" required><% if (ordenGarantia) { %><option value="CARGO_GARANTIA" selected>Cargo a garantía</option><% } else { %><option value="">Selecciona una opción</option><option value="EFECTIVO">Efectivo</option><option value="TRANSFERENCIA">Transferencia</option><option value="TARJETA">Tarjeta</option><% } %></select></div><div class="actions"><button class="btn btn-delivery" type="submit" onclick="return confirm('¿Confirmas el cierre y la entrega del equipo? Esta acción cerrará la orden.');">REGISTRAR <% if (ordenGarantia) { %>GARANTÍA Y ENTREGAR EQUIPO<% } else { %>COBRO Y ENTREGAR EQUIPO<% } %></button></div></form>
<% } %></div></div>
<div class="footer">FIXCELL · Gestión de reparaciones</div><div class="actions page-bottom-actions"><a class="btn btn-secondary" href="Ordenes.jsp">Volver a órdenes</a></div></main></div>

<script>
(function(){
    var ordenEntregada = <%= ordenEntregada %>;
    if (ordenEntregada) {
        document.querySelectorAll('form:not(.close-order-form) button, form:not(.close-order-form) input, form:not(.close-order-form) select, form:not(.close-order-form) textarea').forEach(function(element){ element.disabled = true; });
        document.querySelectorAll('form:not(.close-order-form) button').forEach(function(element){ element.style.display = 'none'; });
    }
})();
</script>
<script>
(function(){
    const tipo = document.getElementById('tipoConceptoPresupuesto');
    const producto = document.getElementById('productoPresupuesto');
    const descripcion = document.getElementById('descripcionConcepto');
    const precio = document.getElementById('precioUnitario');
    if (!tipo || !producto || !descripcion || !precio) return;
    function cargarDatosProducto(){
        const opcion = producto.options[producto.selectedIndex];
        if (tipo.value === 'REPUESTO' && producto.value !== '0' && opcion) {
            descripcion.value = opcion.dataset.nombre || '';
            precio.value = opcion.dataset.precio || '0.00';
        } else if (producto.value === '0') {
            precio.value = '';
        }
    }
    producto.addEventListener('change', cargarDatosProducto);
    tipo.addEventListener('change', function(){
        if (tipo.value !== 'REPUESTO') {
            producto.value = '0';
            precio.value = '';
        }
    });
})();
</script>
</body></html>
