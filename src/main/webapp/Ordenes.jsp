<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.time.*"%>
<%@page import="java.time.temporal.ChronoUnit"%>
<%!
    private String attrEsc(String value) {
        if (value == null) return "";
        return value.replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;");
    }
%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }

    String mensaje = "";
    String tipoMensaje = "";
    Connection conexion = null;

    if ("POST".equalsIgnoreCase(request.getMethod())) {
        request.setCharacterEncoding("UTF-8");
        String dni = request.getParameter("dni");
        String nombreCliente = request.getParameter("nombreCliente");
        String telefono = request.getParameter("telefono");
        String idTecnico = request.getParameter("idTecnico");
        String tipoOrden = request.getParameter("tipoOrden");
        String ordenOriginal = request.getParameter("ordenOriginal");
        String marca = request.getParameter("marca");
        String modelo = request.getParameter("modelo");
        String imei = request.getParameter("imei");
        String color = request.getParameter("color");
        String clave = request.getParameter("clave");
        String estadoFisico = request.getParameter("estadoFisico");
        String accesorios = request.getParameter("accesorios");
        String problema = request.getParameter("problema");

        if (dni == null || dni.trim().isEmpty() || nombreCliente == null || nombreCliente.trim().isEmpty()
                || telefono == null || telefono.trim().isEmpty() || idTecnico == null || idTecnico.isEmpty()
                || marca == null || marca.trim().isEmpty() || modelo == null || modelo.trim().isEmpty()
                || problema == null || problema.trim().isEmpty()
                || tipoOrden == null || !Arrays.asList("NORMAL", "GARANTIA").contains(tipoOrden)
                || ("GARANTIA".equals(tipoOrden) && (ordenOriginal == null || ordenOriginal.trim().isEmpty()))) {
            mensaje = "Completa los campos obligatorios marcados con *.";
            tipoMensaje = "error";
        } else {
            try {
                conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion();
                conexion.setAutoCommit(false);

                Integer idOrdenOriginal = null;
                if ("GARANTIA".equals(tipoOrden)) {
                    idOrdenOriginal = Integer.parseInt(ordenOriginal);
                    String validarGarantia = "SELECT c.DNI, c.Nombre AS Cliente, c.Telefono, o.Marca, o.Modelo, o.IMEI, o.Color, o.ContrasenaDesbloqueo FROM ORDENES o INNER JOIN CLIENTES c ON o.IdCliente = c.IdCliente WHERE o.IdOrden = ? AND o.EstadoOrden = 'ENTREGADO' AND o.TipoOrden = 'NORMAL' AND o.FechaEntrega IS NOT NULL AND DATEADD(DAY, 30, CAST(o.FechaEntrega AS DATE)) >= CAST(CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'Central America Standard Time' AS datetime) AS DATE)";
                    try (PreparedStatement psVal = conexion.prepareStatement(validarGarantia)) {
                         psVal.setInt(1, idOrdenOriginal);
                         try (ResultSet rsVal = psVal.executeQuery()) {
                             if (!rsVal.next()) throw new IllegalArgumentException("La orden original no existe o su garantía ya venció.");
                             // En garantía, los datos se recuperan de la orden original y no del formulario.
                             dni = rsVal.getString("DNI");
                             nombreCliente = rsVal.getString("Cliente");
                             telefono = rsVal.getString("Telefono");
                             marca = rsVal.getString("Marca");
                             modelo = rsVal.getString("Modelo");
                             imei = rsVal.getString("IMEI");
                             color = rsVal.getString("Color");
                             clave = rsVal.getString("ContrasenaDesbloqueo");
                         }
                    }
                }

                int idCliente;
                String consultaCliente = "SELECT IdCliente FROM CLIENTES WHERE DNI = ?";
                try (PreparedStatement psCliente = conexion.prepareStatement(consultaCliente)) {
                    psCliente.setString(1, dni.trim());
                    try (ResultSet rsCliente = psCliente.executeQuery()) {
                        if (rsCliente.next()) {
                            idCliente = rsCliente.getInt("IdCliente");
                            try (PreparedStatement psActualizar = conexion.prepareStatement(
                                    "UPDATE CLIENTES SET Nombre = ?, Telefono = ? WHERE IdCliente = ?")) {
                                psActualizar.setString(1, nombreCliente.trim());
                                psActualizar.setString(2, telefono.trim());
                                psActualizar.setInt(3, idCliente);
                                psActualizar.executeUpdate();
                            }
                        } else {
                            try (PreparedStatement psNuevo = conexion.prepareStatement(
                                    "INSERT INTO CLIENTES (DNI, Nombre, Telefono) VALUES (?, ?, ?)", Statement.RETURN_GENERATED_KEYS)) {
                                psNuevo.setString(1, dni.trim());
                                psNuevo.setString(2, nombreCliente.trim());
                                psNuevo.setString(3, telefono.trim());
                                psNuevo.executeUpdate();
                                try (ResultSet keys = psNuevo.getGeneratedKeys()) {
                                    if (!keys.next()) throw new SQLException("No se pudo obtener el ID del cliente.");
                                    idCliente = keys.getInt(1);
                                }
                            }
                        }
                    }
                }

                String numeroOrden;
                try (PreparedStatement psNum = conexion.prepareStatement(
                        "SELECT ISNULL(MAX(TRY_CONVERT(INT, SUBSTRING(NumeroOrden, 5, 20))), 0) + 1 AS Siguiente FROM ORDENES WITH (UPDLOCK, HOLDLOCK)")) {
                    try (ResultSet rsNum = psNum.executeQuery()) {
                        rsNum.next();
                        numeroOrden = String.format("ORD-%05d", rsNum.getInt("Siguiente"));
                    }
                }

                String sqlOrden = "INSERT INTO ORDENES (NumeroOrden, IdCliente, IdTecnico, IdAdministrador, TipoOrden, IdOrdenOriginal, Marca, Modelo, IMEI, Color, ContrasenaDesbloqueo, EstadoFisico, AccesoriosRecibidos, ProblemaReportado, EstadoOrden, FechaRecepcion) "
                        + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'RECIBIDO', CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'Central America Standard Time' AS datetime))";
                try (PreparedStatement psOrden = conexion.prepareStatement(sqlOrden)) {
                    psOrden.setString(1, numeroOrden);
                    psOrden.setInt(2, idCliente);
                    psOrden.setInt(3, Integer.parseInt(idTecnico));
                    psOrden.setInt(4, (Integer) session.getAttribute("idAdministrador"));
                    psOrden.setString(5, tipoOrden);
                    if (idOrdenOriginal == null) psOrden.setNull(6, Types.INTEGER); else psOrden.setInt(6, idOrdenOriginal);
                    psOrden.setString(7, marca.trim());
                    psOrden.setString(8, modelo.trim());
                    psOrden.setString(9, (imei == null || imei.trim().isEmpty()) ? null : imei.trim());
                    psOrden.setString(10, (color == null || color.trim().isEmpty()) ? null : color.trim());
                    psOrden.setString(11, (clave == null || clave.trim().isEmpty()) ? null : clave.trim());
                    psOrden.setString(12, (estadoFisico == null || estadoFisico.trim().isEmpty()) ? null : estadoFisico.trim());
                    psOrden.setString(13, (accesorios == null || accesorios.trim().isEmpty()) ? null : accesorios.trim());
                    psOrden.setString(14, problema.trim());
                    psOrden.executeUpdate();
                }
                conexion.commit();
                conexion.setAutoCommit(true);
                mensaje = "Orden " + numeroOrden + " registrada correctamente.";
                tipoMensaje = "success";
            } catch (Exception e) {
                mensaje = "No se pudo registrar la orden. Verifica los datos e intenta nuevamente.";
                tipoMensaje = "error";
                if (conexion != null) {
                    try { conexion.rollback(); conexion.setAutoCommit(true); } catch (SQLException ignored) {}
                }
                System.err.println("Error al registrar orden: " + e.getMessage());
            } finally {
                if (conexion != null) { try { conexion.close(); } catch (SQLException ignored) {} }
            }
        }
    }

    List<Map<String, String>> tecnicos = new ArrayList<>();
    List<Map<String, String>> ordenes = new ArrayList<>();
    List<Map<String, String>> originalesGarantia = new ArrayList<>();
    try {
        conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion();
        try (PreparedStatement ps = conexion.prepareStatement("SELECT IdTecnico, Nombre FROM TECNICOS WHERE Estado = 1 ORDER BY Nombre");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, String> t = new HashMap<>();
                t.put("id", rs.getString("IdTecnico"));
                t.put("nombre", rs.getString("Nombre"));
                tecnicos.add(t);
            }
        }
        String sqlGarantias = "SELECT o.IdOrden, o.NumeroOrden, c.Nombre AS Cliente, c.DNI, c.Telefono, o.Marca, o.Modelo, o.IMEI, o.Color, o.ContrasenaDesbloqueo, o.EstadoFisico, o.AccesoriosRecibidos, o.FechaEntrega FROM ORDENES o INNER JOIN CLIENTES c ON o.IdCliente=c.IdCliente WHERE o.EstadoOrden='ENTREGADO' AND o.TipoOrden='NORMAL' AND o.FechaEntrega IS NOT NULL AND DATEADD(DAY, 30, CAST(o.FechaEntrega AS DATE)) >= CAST(CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'Central America Standard Time' AS datetime) AS DATE) ORDER BY o.IdOrden DESC";
        try (PreparedStatement ps = conexion.prepareStatement(sqlGarantias); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String,String> og = new HashMap<>();
                og.put("id", rs.getString("IdOrden"));
                og.put("numero", rs.getString("NumeroOrden"));
                og.put("cliente", rs.getString("Cliente"));
                og.put("equipo", rs.getString("Marca") + " " + rs.getString("Modelo"));
                og.put("dni", rs.getString("DNI"));
                og.put("telefono", rs.getString("Telefono"));
                og.put("marca", rs.getString("Marca"));
                og.put("modelo", rs.getString("Modelo"));
                og.put("imei", rs.getString("IMEI"));
                og.put("color", rs.getString("Color"));
                og.put("clave", rs.getString("ContrasenaDesbloqueo"));
                og.put("estadoFisico", rs.getString("EstadoFisico"));
                og.put("accesorios", rs.getString("AccesoriosRecibidos"));
                og.put("entrega", rs.getString("FechaEntrega"));
                originalesGarantia.add(og);
            }
        }
        String sqlLista = "SELECT TOP 100 o.NumeroOrden, o.FechaRecepcion, o.FechaEntrega, o.TipoOrden, o.Marca, o.Modelo, o.EstadoOrden, c.Nombre AS Cliente, t.Nombre AS Tecnico "
                + "FROM ORDENES o INNER JOIN CLIENTES c ON o.IdCliente = c.IdCliente INNER JOIN TECNICOS t ON o.IdTecnico = t.IdTecnico ORDER BY o.IdOrden DESC";
        try (PreparedStatement ps = conexion.prepareStatement(sqlLista); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, String> o = new HashMap<>();
                o.put("numero", rs.getString("NumeroOrden"));
                o.put("fecha", rs.getString("FechaRecepcion"));
                o.put("equipo", rs.getString("Marca") + " " + rs.getString("Modelo"));
                o.put("cliente", rs.getString("Cliente"));
                o.put("tecnico", rs.getString("Tecnico"));
                o.put("estado", rs.getString("EstadoOrden"));
                o.put("tipo", rs.getString("TipoOrden"));
                java.sql.Timestamp entrega = rs.getTimestamp("FechaEntrega");
                if ("ENTREGADO".equals(rs.getString("EstadoOrden")) && "NORMAL".equals(rs.getString("TipoOrden")) && entrega != null) {
                    LocalDate fechaEntrega = entrega.toLocalDateTime().toLocalDate();
                    LocalDate vencimiento = fechaEntrega.plusDays(30);
                    long diasRestantes = ChronoUnit.DAYS.between(LocalDate.now(ZoneId.of("America/Tegucigalpa")), vencimiento);
                    o.put("garantia", diasRestantes >= 0 ? (diasRestantes == 0 ? "VENCE HOY" : diasRestantes + " DÍAS") : "VENCIDA");
                    o.put("garantiaEstado", diasRestantes >= 0 ? "vigente" : "vencida");
                    o.put("vence", vencimiento.toString());
                } else {
                    o.put("garantia", "");
                    o.put("garantiaEstado", "");
                    o.put("vence", "");
                }
                ordenes.add(o);
            }
        }
    } catch (Exception e) {
        System.err.println("Error al cargar órdenes: " + e.getMessage());
    } finally {
        if (conexion != null) { try { conexion.close(); } catch (SQLException ignored) {} }
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FIXCELL | Órdenes</title>
    
<link rel="stylesheet" href="assets/app.css?v=sesion-3">
<script src="assets/app.js" defer></script>
</head>
<body class="page-orders">
<div class="layout">
    <aside class="sidebar">
        <jsp:include page="Menu.jsp" />
    </aside>
    <main class="main">
        <header class="topbar"><div><div class="top-label">Administración</div><h1>Recepción de Órdenes</h1></div></header>
        <div class="section-heading">Registro de equipos y control de recepción</div>
        <% if (!mensaje.isEmpty()) { %><div class="notice <%= tipoMensaje %>"><%= mensaje %></div><% } %>
        <section class="content-grid">
            <div class="panel">
                <div class="panel-header"><div class="panel-title">Recibir equipo</div><div class="panel-tag">Nueva orden</div></div>
                <div class="panel-content">
                    <form method="post" action="Ordenes.jsp">
                        <div class="form-group"><label>Tipo de orden *</label><select name="tipoOrden" id="tipoOrden" required><option value="NORMAL">Reparación normal</option><option value="GARANTIA">Garantía</option></select></div>
                        <div class="form-group" id="grupoOrdenOriginal" style="display:none"><label>Orden original *</label><select name="ordenOriginal" id="ordenOriginal"><option value="">Seleccionar orden entregada con garantía vigente</option><% for (Map<String,String> og : originalesGarantia) { %><option value="<%= og.get("id") %>" data-dni="<%= attrEsc(og.get("dni")) %>" data-nombre="<%= attrEsc(og.get("cliente")) %>" data-telefono="<%= attrEsc(og.get("telefono")) %>" data-marca="<%= attrEsc(og.get("marca")) %>" data-modelo="<%= attrEsc(og.get("modelo")) %>" data-imei="<%= attrEsc(og.get("imei")) %>" data-color="<%= attrEsc(og.get("color")) %>" data-clave="<%= attrEsc(og.get("clave")) %>"><%= og.get("numero") %> · <%= og.get("cliente") %> · <%= og.get("equipo") %></option><% } %></select></div>
                        <div class="form-group"><label>DNI del cliente *</label><input name="dni" required maxlength="20" placeholder="Número de identidad"></div>
                        <div class="form-group"><label>Nombre completo *</label><input name="nombreCliente" required maxlength="100" placeholder="Nombre del cliente"></div>
                        <div class="form-group"><label>Teléfono *</label><input name="telefono" required maxlength="20" placeholder="Número de contacto"></div>
                        <div class="two-cols"><div class="form-group"><label>Marca *</label><input name="marca" required maxlength="50" placeholder="Samsung, Apple..."></div><div class="form-group"><label>Modelo *</label><input name="modelo" required maxlength="100" placeholder="Modelo del equipo"></div></div>
                        <div class="two-cols"><div class="form-group"><label>IMEI</label><input name="imei" maxlength="30" placeholder="IMEI"></div><div class="form-group"><label>Color</label><input name="color" maxlength="30" placeholder="Color"></div></div>
                        <div class="form-group"><label>Clave de desbloqueo</label><input name="clave" maxlength="100" placeholder="Clave, PIN o patrón (si aplica)"></div>
                        <div class="form-group"><label>Estado físico del equipo</label><textarea name="estadoFisico" maxlength="500" placeholder="Describir golpes, rayones, pantalla, etc."></textarea></div>
                        <div class="form-group"><label>Accesorios recibidos</label><textarea name="accesorios" maxlength="300" placeholder="Cargador, caja, SIM, etc."></textarea></div>
                        <div class="form-group"><label>Problema reportado *</label><textarea name="problema" required maxlength="500" placeholder="Describe el problema que reporta el cliente"></textarea></div>
                        <div class="form-group"><label>Técnico asignado *</label><select name="idTecnico" required><option value="">Seleccionar técnico</option><% for (Map<String,String> t : tecnicos) { %><option value="<%= t.get("id") %>"><%= t.get("nombre") %></option><% } %></select></div>
                        <button class="btn btn-primary" type="submit">Registrar recepción</button>
                    </form>
                </div>
            </div>
            <div class="panel">
                <div class="panel-header"><div class="panel-title">Órdenes registradas</div><div class="panel-tag">Recepciones recientes</div></div>
                <div class="panel-content">
                    <div class="table-toolbar"><input type="text" id="buscarOrden" class="search" placeholder="Buscar orden, cliente o equipo..."><div style="font-size:10px;color:#777;letter-spacing:1px">MOSTRANDO <%= ordenes.size() %> REGISTROS</div></div>
                    <div class="table-container"><table><thead><tr><th>Orden / garantía</th><th>Fecha</th><th>Cliente</th><th>Equipo</th><th>Técnico</th><th>Estado</th></tr></thead><tbody id="tablaOrdenes">
                        <% if (ordenes.isEmpty()) { %><tr><td colspan="6" class="empty">No hay órdenes registradas.</td></tr><% } else { for (Map<String,String> o : ordenes) { %>
                        <tr><td><strong><a href="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(o.get("numero"), "UTF-8") %>" style="color:#245c85;text-decoration:none"><%= o.get("numero") %></a></strong>
                        <% if (!o.get("garantia").isEmpty()) { %><div class="warranty-badge <%= o.get("garantiaEstado") %>"><%= o.get("garantia") %><% if ("vigente".equals(o.get("garantiaEstado"))) { %> · VENCE <%= o.get("vence") %><% } %></div><% } else if ("GARANTIA".equals(o.get("tipo"))) { %><div class="warranty-badge garantia">Orden de garantía</div><% } %></td><td><%= o.get("fecha") %></td><td><%= o.get("cliente") %></td><td><%= o.get("equipo") %></td><td><%= o.get("tecnico") %></td><td><span class="state<%= "ENTREGADO".equals(o.get("estado")) ? " is-delivered" : "" %>"><%= o.get("estado") %></span></td></tr>
                        <% } } %>
                    </tbody></table></div>
                </div>
            </div>
        </section>
        <div class="footer">FIXCELL · Gestión de reparaciones</div>
    </main>
</div>
<script>
const tipoOrdenSelect = document.getElementById('tipoOrden');
const grupoOrdenOriginal = document.getElementById('grupoOrdenOriginal');
const ordenOriginalSelect = document.getElementById('ordenOriginal');
const camposGarantia = {
    dni: document.querySelector('[name="dni"]'),
    nombreCliente: document.querySelector('[name="nombreCliente"]'),
    telefono: document.querySelector('[name="telefono"]'),
    marca: document.querySelector('[name="marca"]'),
    modelo: document.querySelector('[name="modelo"]'),
    imei: document.querySelector('[name="imei"]'),
    color: document.querySelector('[name="color"]'),
    clave: document.querySelector('[name="clave"]')
};
function limpiarCamposGarantia(){
    Object.values(camposGarantia).forEach(c => { c.value = ''; c.readOnly = false; });
}
function aplicarOrdenOriginal(){
    const esGarantia = tipoOrdenSelect.value === 'GARANTIA';
    grupoOrdenOriginal.style.display = esGarantia ? '' : 'none';
    ordenOriginalSelect.required = esGarantia;
    if (!esGarantia) { limpiarCamposGarantia(); return; }
    const opt = ordenOriginalSelect.options[ordenOriginalSelect.selectedIndex];
    if (!opt || !opt.value) { limpiarCamposGarantia(); return; }
    const datos = {dni:'dni', nombreCliente:'nombre', telefono:'telefono', marca:'marca', modelo:'modelo', imei:'imei', color:'color', clave:'clave'};
    Object.entries(datos).forEach(([campo,atributo]) => {
        camposGarantia[campo].value = opt.dataset[atributo] || '';
        camposGarantia[campo].readOnly = true;
    });
}
tipoOrdenSelect.addEventListener('change', aplicarOrdenOriginal);
ordenOriginalSelect.addEventListener('change', aplicarOrdenOriginal);
// Inicializa el formulario si se conserva una selección tras una validación.
const buscar = document.getElementById('buscarOrden');
buscar.addEventListener('input', function(){
    const filtro = this.value.toLowerCase();
    document.querySelectorAll('#tablaOrdenes tr').forEach(function(fila){
        fila.style.display = fila.textContent.toLowerCase().includes(filtro) ? '' : 'none';
    });
});
</script>
</body>
</html>
