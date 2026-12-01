<%@ page contentType="text/html;charset=UTF-8" %>
<%
String paginaActiva = request.getRequestURI();
paginaActiva = paginaActiva.substring(paginaActiva.lastIndexOf('/') + 1);
String nombreMenu = String.valueOf(session.getAttribute("nombreAdministrador") != null ? session.getAttribute("nombreAdministrador") : "Administrador");
String nombreMenuSeguro = nombreMenu.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
String[][] enlacesMenu = {
    {"Inicio.jsp", "Inicio", "M3 10 12 3l9 7M5 9v12h14V9M9 21v-8h6v8"},
    {"Ordenes.jsp", "Órdenes", "M8 4H5v17h14V4h-3M8 3h8v4H8zM8 12h8M8 16h5"},
    {"Tecnicos.jsp", "Técnicos", "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"},
    {"Inventario.jsp", "Inventario", "m12 3 9 5-9 5-9-5 9-5ZM3 8v9l9 5 9-5V8M12 13v9M7.5 5.5l9 5"},
    {"Facturacion.jsp", "Facturación", "M5 3h14v19l-3-2-4 2-4-2-3 2V3ZM8 8h8M8 12h8M8 16h4"},
    {"Usuarios.jsp", "Usuarios", "M12 3 3 7v5c0 5 9 10 9 10s9-5 9-10V7l-9-4ZM9 12l2 2 4-4"}
};
%>
<a class="brand" href="Inicio.jsp" aria-label="FIXCELL, inicio"><span class="brand-mark" aria-hidden="true"><span></span><span></span><span></span></span><span><strong>FIXCELL</strong><small>Gestión del taller</small></span></a>
<div class="menu-label">ESPACIO DE TRABAJO</div>
<nav class="menu" aria-label="Navegación principal">
<% for (String[] enlaceMenu : enlacesMenu) {
boolean activoMenu = paginaActiva.equals(enlaceMenu[0]) || (paginaActiva.equals("OrdenDetalle.jsp") && enlaceMenu[0].equals("Ordenes.jsp")) || (paginaActiva.equals("FacturaDetalle.jsp") && enlaceMenu[0].equals("Facturacion.jsp"));
%>
<a href="<%= enlaceMenu[0] %>" class="<%= activoMenu ? "active" : "" %>" <%= activoMenu ? "aria-current=\"page\"" : "" %>><span class="menu-icon"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="<%= enlaceMenu[2] %>"/></svg></span><%= enlaceMenu[1] %></a>
<% } %>
</nav>
<div class="sidebar-bottom"><div class="admin-info"><div class="admin-avatar" aria-hidden="true">A</div><div><div class="admin-name"><%= nombreMenuSeguro %></div><div class="admin-role">Administración</div></div></div><button class="logout-button" type="button" aria-haspopup="dialog"
        onclick="document.getElementById('logoutDialog').showModal()">
    <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9 21H4V3h5M10 12h11m-4-4 4 4-4 4"/></svg>
    Cerrar sesión
</button>
</div>
<dialog id="logoutDialog" class="logout-dialog" aria-labelledby="logoutTitle" aria-describedby="logoutDescription">
    <h2 id="logoutTitle">¿Quieres cerrar sesión?</h2>
    <p id="logoutDescription">Volverás a la pantalla de inicio de sesión.</p>
    <form action="LogoutServlet" method="post" class="logout-dialog-actions">
        <button type="submit" formmethod="dialog" class="btn btn-secondary" autofocus>Cancelar</button>
        <button type="submit" class="btn btn-danger">Cerrar sesión</button>
    </form>
</dialog>
