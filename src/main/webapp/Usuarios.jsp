<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }
    String nombreEditar = request.getAttribute("nombreIngresado") != null ? (String) request.getAttribute("nombreIngresado") : "";
    String usuarioEditar = request.getAttribute("usuarioIngresado") != null ? (String) request.getAttribute("usuarioIngresado") : "";
    String idEditar = request.getAttribute("idEditar") != null ? String.valueOf(request.getAttribute("idEditar")) : null;
    boolean errorCampos = Boolean.TRUE.equals(request.getAttribute("errorCampos"));
%>
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>FIXCELL | Usuarios</title>

<link rel="stylesheet" href="assets/app.css?v=sesion-3">
<script src="assets/app.js" defer></script>
</head>
<body class="page-users">
<div class="layout">
<aside class="sidebar">
        <jsp:include page="Menu.jsp" />
    </aside>
<main class="main">
<header class="topbar"><div><div class="top-label">Administración</div><h1>Gestión de Usuarios</h1></div></header>
<div class="section-heading">Registro y control de acceso al sistema</div>
<section class="content-grid">
<div class="panel"><div class="panel-header"><div class="panel-title"><%= idEditar != null ? "Editar usuario" : "Registrar usuario" %></div><div class="panel-tag"><%= idEditar != null ? "Actualización" : "Nuevo registro" %></div></div>
<div class="panel-content">
<form action="UsuariosServlet" method="POST">
<input type="hidden" name="accion" value="<%= idEditar != null ? "actualizar" : "registrar" %>">
<% if(idEditar != null){ %><input type="hidden" name="id" value="<%= idEditar %>"><% } %>
<div class="form-group"><label for="nombre">Nombre completo</label><input type="text" id="nombre" maxlength="100" name="nombre" placeholder="Nombre del usuario" value="<%= nombreEditar %>" required></div>
<div class="form-group"><label for="usuario">Nombre de usuario</label><input type="text" id="usuario" maxlength="50" name="usuario" placeholder="Usuario para iniciar sesión" value="<%= usuarioEditar %>" required autocomplete="off"></div>
<div class="form-group"><label for="contrasena"><%= idEditar != null ? "Nueva contraseña (opcional)" : "Contraseña" %></label><input type="password" id="contrasena" maxlength="255" name="contrasena" placeholder="<%= idEditar != null ? "Dejar vacío para conservar" : "Crear contraseña" %>" <%= idEditar == null ? "required" : "" %> autocomplete="new-password"></div>
<div class="form-group"><label for="confirmarContrasena">Confirmar contraseña</label><input type="password" id="confirmarContrasena" maxlength="255" name="confirmarContrasena" placeholder="Repetir contraseña" <%= idEditar == null ? "required" : "" %> autocomplete="new-password"></div>
<div class="form-buttons"><button type="submit" class="btn btn-primary"><%= idEditar != null ? "Guardar cambios" : "Registrar usuario" %></button><button type="reset" class="btn btn-secondary">Limpiar</button><% if(idEditar != null){ %><a href="Usuarios.jsp" class="btn btn-secondary">Cancelar</a><% } %></div>
</form>
</div></div>
<div class="panel"><div class="panel-header"><div class="panel-title">Usuarios registrados</div><div class="panel-tag">Control de acceso</div></div><div class="panel-content">
<div class="table-toolbar"><div style="font-size:11px;color:#777782;letter-spacing:1px">Cuentas del sistema</div><input type="text" id="buscarUsuario" class="search" placeholder="Buscar por nombre o usuario..."></div>
<div class="table-container"><table><thead><tr><th>Nombre</th><th>Usuario</th><th>Estado</th><th>Acción</th></tr></thead><tbody>
<%
String sqlUsuarios = "SELECT IdAdministrador, Nombre, Usuario, Estado FROM ADMINISTRADOR ORDER BY IdAdministrador DESC";
try(java.sql.Connection conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion();
    java.sql.PreparedStatement psUsuarios = conexion != null ? conexion.prepareStatement(sqlUsuarios) : null;
    java.sql.ResultSet rsUsuarios = psUsuarios != null ? psUsuarios.executeQuery() : null){
    boolean hayUsuarios = false;
    if(rsUsuarios != null){
        while(rsUsuarios.next()){
            hayUsuarios = true;
            int idUsuario = rsUsuarios.getInt("IdAdministrador");
            String nombreUsuario = rsUsuarios.getString("Nombre");
            String loginUsuario = rsUsuarios.getString("Usuario");
            boolean activo = rsUsuarios.getBoolean("Estado");
%>
<tr><td><%= nombreUsuario %></td><td><%= loginUsuario %></td><td><span class="status <%= activo ? "status-active" : "status-inactive" %>"><%= activo ? "Activo" : "Inactivo" %></span></td><td><a href="UsuariosServlet?editar=<%= idUsuario %>" class="btn btn-editar" style="text-decoration:none;display:inline-block;margin-bottom:5px">Editar</a><form action="UsuariosServlet" method="POST" style="margin:0"><input type="hidden" name="accion" value="<%= activo ? "desactivar" : "reactivar" %>"><input type="hidden" name="id" value="<%= idUsuario %>"><% if (String.valueOf(session.getAttribute("idAdministrador")).equals(String.valueOf(idUsuario))) { %><span class="account-note">Tu cuenta</span><% } else { %><button type="submit" class="<%= activo ? "btn-danger" : "btn-primary" %>"><%= activo ? "Desactivar" : "Reactivar" %></button><% } %></form></td></tr>
<%
        }
    }
    if(!hayUsuarios){
%>
<tr><td colspan="4"><div class="empty-state"><div class="empty-symbol">⌁</div><p>No hay usuarios registrados.</p></div></td></tr>
<%
    }
}catch(Exception e){
    System.err.println("Error al consultar usuarios: " + e.getMessage());
%>
<tr><td colspan="4"><div class="empty-state">Error al cargar usuarios.</div></td></tr>
<%
}
%>
</tbody></table></div></div></div>
</section>
<div class="footer">FIXCELL · Gestión de reparaciones</div>
</main></div>
<script>
const buscador=document.getElementById('buscarUsuario');
buscador.addEventListener('input',function(){const filtro=this.value.toLowerCase();document.querySelectorAll('tbody tr').forEach(fila=>{const texto=fila.cells.length>2?(fila.cells[0].textContent+' '+fila.cells[1].textContent).toLowerCase():'';fila.style.display=texto.includes(filtro)?'':'none';});});
const form=document.querySelector('form[action="UsuariosServlet"]');
form.addEventListener('submit',function(e){const pass=document.getElementById('contrasena').value;const confirm=document.getElementById('confirmarContrasena').value;if(pass!==confirm){e.preventDefault();alert('Las contraseñas no coinciden.');}});
</script>
</body>
</html>
