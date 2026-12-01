<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }

    boolean accesoReciente = Boolean.TRUE.equals(session.getAttribute("accesoReciente"));
    session.removeAttribute("accesoReciente");
    String nombreAdministrador = (String) session.getAttribute("nombreAdministrador");

    int ordenesMes = 0, pendientes = 0, entregadosMes = 0;
    java.math.BigDecimal ingresosMes = java.math.BigDecimal.ZERO;
    java.util.List<java.util.Map<String, String>> actividad = new java.util.ArrayList<>();
    try (java.sql.Connection con = hn.edu.fixcell.conexion.ConexionDB.getConexion()) {
        if (con != null) {
            String hoySql = "CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'Central America Standard Time' AS datetime)";
            String mesSql = "DATEFROMPARTS(YEAR(" + hoySql + "), MONTH(" + hoySql + "), 1)";
            try (java.sql.PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM ORDENES WHERE FechaRecepcion >= " + mesSql + " AND FechaRecepcion < DATEADD(MONTH, 1, " + mesSql + ")"); java.sql.ResultSet rs = ps.executeQuery()) { if (rs.next()) ordenesMes = rs.getInt(1); }
            try (java.sql.PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM ORDENES WHERE EstadoOrden = 'RECIBIDO'"); java.sql.ResultSet rs = ps.executeQuery()) { if (rs.next()) pendientes = rs.getInt(1); }
            try (java.sql.PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM ORDENES WHERE EstadoOrden = 'ENTREGADO' AND FechaEntrega >= " + mesSql + " AND FechaEntrega < DATEADD(MONTH, 1, " + mesSql + ")"); java.sql.ResultSet rs = ps.executeQuery()) { if (rs.next()) entregadosMes = rs.getInt(1); }
            try (java.sql.PreparedStatement ps = con.prepareStatement("SELECT COALESCE(SUM(TotalPagado), 0) FROM ORDENES WHERE EstadoOrden = 'ENTREGADO' AND TipoOrden = 'NORMAL' AND FechaEntrega >= " + mesSql + " AND FechaEntrega < DATEADD(MONTH, 1, " + mesSql + ")"); java.sql.ResultSet rs = ps.executeQuery()) { if (rs.next()) ingresosMes = rs.getBigDecimal(1); }
            String sqlActividad = "SELECT TOP 6 o.NumeroOrden, o.FechaRecepcion, o.Marca, o.Modelo, o.EstadoOrden, c.Nombre AS Cliente FROM ORDENES o INNER JOIN CLIENTES c ON o.IdCliente = c.IdCliente ORDER BY o.IdOrden DESC";
            try (java.sql.PreparedStatement ps = con.prepareStatement(sqlActividad); java.sql.ResultSet rs = ps.executeQuery()) {
                while (rs.next()) { java.util.Map<String,String> f = new java.util.HashMap<>(); f.put("numero",rs.getString("NumeroOrden")); f.put("fecha",rs.getString("FechaRecepcion")); f.put("equipo",rs.getString("Marca") + " " + rs.getString("Modelo")); f.put("estado",rs.getString("EstadoOrden")); f.put("cliente",rs.getString("Cliente")); actividad.add(f); }
            }
        }
    } catch (Exception e) { System.err.println("Error al cargar panel de inicio: " + e.getMessage()); }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FIXCELL | Inicio</title>

    
<link rel="stylesheet" href="assets/app.css">
    <link rel="stylesheet" href="assets/login.css">
<script src="assets/app.js" defer></script>
</head>

<body class="page-home<%= accesoReciente ? " entry-transition" : "" %>">

<div class="layout">

    
    <aside class="sidebar">
        <jsp:include page="Menu.jsp" />
    </aside>

    
    <main class="main">

        <header class="topbar">
            <div>
                <div class="top-label">Administración</div>
                <h1>Panel de Inicio</h1>
            </div>
        </header>

        
        <section class="welcome">
            <div class="welcome-copy">
            <div class="welcome-label">Tu taller, al día</div>

            <h2>Bienvenido, <%= nombreAdministrador != null ? nombreAdministrador : "Administrador" %></h2>

            <p>Consulta las reparaciones pendientes, recibe equipos y mantén el trabajo en orden.</p>
            <div class="welcome-actions"><a href="Ordenes.jsp" class="btn btn-primary">Recibir un equipo <span aria-hidden="true">→</span></a><a href="Inventario.jsp" class="btn btn-secondary">Ver inventario</a></div>
            </div>
            <div class="welcome-art" aria-hidden="true">
                <svg viewBox="0 0 360 260" focusable="false">
                    <defs>
                        <linearGradient id="welcomeScreen" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#294d68"/><stop offset="1" stop-color="#17364f"/></linearGradient>
                        <clipPath id="welcomeScreenClip"><rect x="147" y="29" width="110" height="191" rx="16"/></clipPath>
                    </defs>
                    <circle cx="191" cy="132" r="103" stroke="#31556f" stroke-width="1"/>
                    <circle class="device-orbit" cx="191" cy="132" r="120" stroke="#3e627b" stroke-width="1" stroke-dasharray="4 12"/>
                    <g class="device-back">
                        <rect x="78" y="58" width="101" height="174" rx="18" fill="#244761" stroke="#52738b" stroke-width="2"/>
                        <rect x="87" y="68" width="42" height="44" rx="11" fill="#17374e" stroke="#52738b"/>
                        <circle cx="99" cy="81" r="6" fill="#0f2538" stroke="#6f8da3"/>
                        <circle cx="117" cy="99" r="6" fill="#0f2538" stroke="#6f8da3"/>
                        <circle cx="117" cy="81" r="3" fill="#b9ccd9"/>
                        <path d="M117 153h22m-11-11v22" stroke="#6a8ba2" stroke-width="3"/>
                    </g>
                    <g class="device-front">
                        <rect x="140" y="22" width="124" height="205" rx="23" fill="#102637" stroke="#87a7bd" stroke-width="2"/>
                        <rect x="147" y="29" width="110" height="191" rx="16" fill="url(#welcomeScreen)"/>
                        <path d="M183 33h38" stroke="#102637" stroke-width="7" stroke-linecap="round"/>
                        <path d="M187 211h30" stroke="#b8cbd8" stroke-width="3" stroke-linecap="round"/>
                        <g stroke="#ff4861" stroke-width="4"><path d="M168 60v16m7-16v16m7-16v16"/></g>
                        <rect x="164" y="94" width="76" height="37" rx="6" fill="#355b75"/>
                        <circle cx="177" cy="112" r="6" fill="#afc7d7"/>
                        <path d="M191 107h36m-36 9h25" stroke="#adc5d5" stroke-width="3" stroke-linecap="round"/>
                        <rect x="164" y="141" width="76" height="37" rx="6" fill="#355b75"/>
                        <path d="m172 159 4 4 7-9" stroke="#a5d1ba" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
                        <path d="M191 154h36m-36 9h25" stroke="#adc5d5" stroke-width="3" stroke-linecap="round"/>
                        <g clip-path="url(#welcomeScreenClip)"><path class="device-shine" d="m110 15 27-15 150 240-27 15Z" fill="#e7f4ff" opacity=".07"/></g>
                    </g>
                    <g class="device-repair">
                        <rect x="252" y="145" width="57" height="57" rx="15" fill="#d83952" stroke="#f16c80"/>
                        <path d="M292 158a9 9 0 0 0-11 11l-13 13 5 5 13-13a9 9 0 0 0 11-11l-6 6-5-5Z" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>
                    </g>
                    <path d="M70 37v12m-6-6h12" stroke="#90b0c6" stroke-width="2"/>
                    <path d="M299 74v10m-5-5h10" stroke="#f36c80" stroke-width="2"/>
                </svg>
            </div>
        </section>

        
        <div class="section-heading">Resumen operativo</div>
        <section class="metrics">
            <a class="metric-card" href="Ordenes.jsp">
                <div class="metric-top"><div class="metric-label">Órdenes del mes</div><div class="metric-symbol">▤</div></div>
                <div class="metric-value"><%= ordenesMes %></div><div class="metric-note">Recibidas este mes</div>
            </a>
            <a class="metric-card" href="Ordenes.jsp">
                <div class="metric-top"><div class="metric-label">Pendientes</div><div class="metric-symbol red">◷</div></div>
                <div class="metric-value red"><%= pendientes %></div><div class="metric-note">Pendientes de entrega</div>
            </a>
            <a class="metric-card" href="Ordenes.jsp">
                <div class="metric-top"><div class="metric-label">Entregados</div><div class="metric-symbol green">✓</div></div>
                <div class="metric-value green"><%= entregadosMes %></div><div class="metric-note">Entregados este mes</div>
            </a>
            <a class="metric-card" href="Facturacion.jsp">
                <div class="metric-top"><div class="metric-label">Ingresos del mes</div><div class="metric-symbol purple">L.</div></div>
                <div class="metric-value purple">L. <%= String.format(java.util.Locale.US, "%,.2f", ingresosMes) %></div><div class="metric-note">Cobros de reparaciones</div>
            </a>
        </section>


        
        <section class="lower-grid">

            <div class="panel">
                <div class="panel-header">
                    <div class="panel-title">Actividad reciente</div>
                    <div class="panel-tag">Últimas recepciones</div>
                </div>

                <div class="panel-content">
                    <% if (actividad.isEmpty()) { %>
                    <div class="empty-state"><div class="empty-symbol">⌁</div><p>No hay órdenes registradas todavía.</p></div>
                    <% } else { %>
                    <div style="overflow-x:auto"><table class="activity-table">
                        <thead><tr><th>Orden</th><th>Fecha</th><th>Cliente</th><th>Equipo</th><th>Estado</th></tr></thead>
                        <tbody><% for (java.util.Map<String,String> o : actividad) { %>
                        <tr><td><a href="OrdenDetalle.jsp?numero=<%= java.net.URLEncoder.encode(o.get("numero"), "UTF-8") %>"><%= o.get("numero") %></a></td><td><%= o.get("fecha") == null ? "" : o.get("fecha") %></td><td><%= o.get("cliente") == null ? "" : o.get("cliente") %></td><td><%= o.get("equipo") %></td><td><span class="state-badge"><%= o.get("estado") %></span></td></tr>
                        <% } %></tbody></table></div>
                    <% } %>
                </div>
            </div>

            <div class="panel">
                <div class="panel-header">
                    <div class="panel-title">Acceso rápido</div>
                    <div class="panel-tag">Herramientas del taller</div>
                </div>

                <div class="panel-content">
                    <div class="quick-links">
                        <a class="quick-link" href="Ordenes.jsp"><span>Registrar reparación</span><span aria-hidden="true">→</span></a>
                        <a class="quick-link" href="Inventario.jsp"><span>Consultar inventario</span><span aria-hidden="true">→</span></a>
                        <a class="quick-link" href="Facturacion.jsp"><span>Consultar facturación</span><span aria-hidden="true">→</span></a>
                    </div>
                </div>
            </div>

        </section>

        <div class="footer">
            FIXCELL · Gestión de reparaciones
        </div>

    </main>

</div>

</body>
</html>
