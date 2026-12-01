<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.Connection,java.sql.PreparedStatement,java.sql.ResultSet,java.sql.SQLException,java.text.NumberFormat,java.util.Locale"%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }
    String buscar = request.getParameter("buscar") == null ? "" : request.getParameter("buscar").trim();
    NumberFormat moneda = new java.text.DecimalFormat("'L. '#,##0.00", java.text.DecimalFormatSymbols.getInstance(java.util.Locale.US));
    int totalFacturas = 0;
    java.math.BigDecimal montoTotal = java.math.BigDecimal.ZERO;
%>
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>FIXCELL | Facturación</title>

<link rel="stylesheet" href="assets/app.css?v=sesion-3">
<script src="assets/app.js" defer></script>
</head>
<body class="page-invoices">
<div class="layout">
<aside class="sidebar"><jsp:include page="Menu.jsp" /></aside>
<main class="main">
<header class="topbar"><div><div class="top-label">Administración</div><h1>Facturación</h1></div></header>
<div class="section-heading">Control y consulta de facturas de reparación</div>
<div class="metrics">
<div class="metric"><div class="metric-label">Facturas registradas</div><div class="metric-value purple">
<% try(Connection con=hn.edu.fixcell.conexion.ConexionDB.getConexion(); PreparedStatement ps=con==null?null:con.prepareStatement("SELECT COUNT(*) FROM FACTURAS F INNER JOIN ORDENES O ON F.IdOrden=O.IdOrden"); ResultSet rs=ps==null?null:ps.executeQuery()){if(rs!=null&&rs.next()){totalFacturas=rs.getInt(1);}}catch(Exception ex){System.err.println("Error al contar facturas: "+ex.getMessage());}%>
<%= totalFacturas %></div></div>
<div class="metric"><div class="metric-label">Total facturado en reparaciones</div><div class="metric-value">
<% try(Connection con=hn.edu.fixcell.conexion.ConexionDB.getConexion(); PreparedStatement ps=con==null?null:con.prepareStatement("SELECT COALESCE(SUM(F.Total),0) FROM FACTURAS F INNER JOIN ORDENES O ON F.IdOrden=O.IdOrden"); ResultSet rs=ps==null?null:ps.executeQuery()){if(rs!=null&&rs.next()){montoTotal=rs.getBigDecimal(1);}}catch(Exception ex){System.err.println("Error al sumar facturación: "+ex.getMessage());}%>
<%= moneda.format(montoTotal) %></div></div>
</div>
<div class="panel"><div class="panel-header"><div class="panel-title">Facturas emitidas</div><div class="panel-tag">Registro de reparaciones</div></div><div class="panel-content">
<div class="toolbar"><form class="search-form" method="get" action="Facturacion.jsp"><input class="search-input" type="text" name="buscar" value="<%= buscar.replace("&","&amp;").replace("\"","&quot;") %>" placeholder="Buscar factura, orden, cliente o DNI..."><button class="btn btn-primary" type="submit">Buscar</button><a class="btn btn-secondary" href="Facturacion.jsp">Limpiar</a></form></div>
<div class="table-container"><table><thead><tr><th>Factura</th><th>Orden</th><th>Cliente</th><th>Tipo</th><th>Fecha</th><th>Forma de pago</th><th>Total</th></tr></thead><tbody>
<%
    String sql="SELECT F.NumeroFactura,F.FechaEmision,F.Subtotal,F.Total,O.NumeroOrden,O.TipoOrden,O.FormaPago,O.TotalPagado,C.Nombre AS Cliente,C.DNI FROM FACTURAS F INNER JOIN ORDENES O ON F.IdOrden=O.IdOrden INNER JOIN CLIENTES C ON O.IdCliente=C.IdCliente WHERE (?='' OR F.NumeroFactura LIKE ? OR O.NumeroOrden LIKE ? OR C.Nombre LIKE ? OR C.DNI LIKE ?) ORDER BY F.IdFactura DESC";
    boolean hay=false;
    try(Connection con=hn.edu.fixcell.conexion.ConexionDB.getConexion(); PreparedStatement ps=con==null?null:con.prepareStatement(sql)){
        if(ps!=null){String filtro="%"+buscar+"%";ps.setString(1,buscar);ps.setString(2,filtro);ps.setString(3,filtro);ps.setString(4,filtro);ps.setString(5,filtro);try(ResultSet rs=ps.executeQuery()){while(rs.next()){hay=true;String tipo=rs.getString("TipoOrden");String pago=rs.getString("FormaPago");if("GARANTIA".equals(tipo)){pago="CARGO A GARANTÍA";}java.sql.Timestamp fecha=rs.getTimestamp("FechaEmision");%>
<tr><td class="invoice-number"><a href="FacturaDetalle.jsp?numero=<%= java.net.URLEncoder.encode(rs.getString("NumeroFactura"), "UTF-8") %>" style="color:#245c85;text-decoration:none"><%= rs.getString("NumeroFactura") %></a></td><td><%= rs.getString("NumeroOrden") %></td><td><%= rs.getString("Cliente") %><br><small style="color:#777">DNI: <%= rs.getString("DNI") %></small></td><td><span class="badge <%= "GARANTIA".equals(tipo)?"warranty":"" %>"><%= "GARANTIA".equals(tipo)?"GARANTÍA":"REPARACIÓN" %></span></td><td><%= fecha==null?"":new java.text.SimpleDateFormat("dd/MM/yyyy HH:mm").format(fecha) %></td><td><%= pago==null?"-":pago %></td><td class="money"><%= moneda.format(rs.getBigDecimal("Total")) %></td></tr>
<% }}}}catch(Exception e){System.err.println("Error al listar facturas: "+e.getMessage());}%>
<% if(!hay){%><tr><td colspan="7"><div class="empty">No se encontraron facturas registradas.</div></td></tr><%}%>
</tbody></table></div></div></div>
<div class="footer">FIXCELL · Gestión de reparaciones</div>
</main></div>
</body>
</html>
