<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }

    String idEditar = request.getParameter("editar");
String nombreEditar = request.getAttribute("nombreIngresado") != null
        ? (String) request.getAttribute("nombreIngresado") : "";

String telefonoEditar = request.getAttribute("telefonoIngresado") != null
        ? (String) request.getAttribute("telefonoIngresado") : "";

String especialidadEditar = request.getAttribute("especialidadIngresada") != null
        ? (String) request.getAttribute("especialidadIngresada") : "";

boolean errorCampos = Boolean.TRUE.equals(request.getAttribute("errorCampos"));

    if (idEditar != null) {
        try (java.sql.Connection conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion()) {

            String sqlEditar = "SELECT * FROM TECNICOS WHERE IdTecnico = ?";
            java.sql.PreparedStatement psEditar = conexion.prepareStatement(sqlEditar);
            psEditar.setInt(1, Integer.parseInt(idEditar));

            java.sql.ResultSet rsEditar = psEditar.executeQuery();

            if (rsEditar.next()) {
                nombreEditar = rsEditar.getString("Nombre");
                telefonoEditar = rsEditar.getString("Telefono");
                especialidadEditar = rsEditar.getString("Especialidad");
            }

            rsEditar.close();
            psEditar.close();

        } catch (Exception e) {
            System.err.println("Error al cargar técnico para editar: " + e.getMessage());
        }
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FIXCELL | Técnicos</title>

    
<link rel="stylesheet" href="assets/app.css?v=sesion-3">
<script src="assets/app.js" defer></script>
</head>

<body class="page-technicians">

<div class="layout">

    
    <aside class="sidebar">
        <jsp:include page="Menu.jsp" />
    </aside>

    
    <main class="main">

        <header class="topbar">
            <div>
                <div class="top-label">Administración</div>
                <h1>Gestión de Técnicos</h1>
            </div>

            
        </header>

        <div class="section-heading">Registro y control de personal técnico</div>

        <section class="content-grid">

            
            <div class="panel">

                <div class="panel-header">
                    <div class="panel-title">Registrar técnico</div>
                    <div class="panel-tag">Nuevo registro</div>
                </div>

                <div class="panel-content">
                    
                    <% if (errorCampos) { %>
    <div style="background: #35151c; border: 1px solid #ff334f;
                color: #ff6677; padding: 12px; margin-bottom: 18px;
                font-size: 12px;">
        ⚠ Todos los campos son obligatorios.
    </div>
<% } %>

                    <form action="TecnicosServlet" method="POST">
                        
                        <input type="hidden" name="accion"
       value="<%= idEditar != null ? "actualizar" : "registrar" %>">

<% if (idEditar != null) { %>
    <input type="hidden" name="id" value="<%= idEditar %>">
<% } %>

                        <div class="form-group">
                            <label for="nombre"
       style="<%= errorCampos && nombreEditar.trim().isEmpty() ? "color: #ff334f;" : "" %>">
    <%= errorCampos && nombreEditar.trim().isEmpty()
            ? "NOMBRE COMPLETO *"
            : "Nombre completo" %>
</label>
                            <input type="text" id="nombre" name="nombre" required maxlength="100"
       placeholder="Nombre del técnico"
       value="<%= nombreEditar %>">
                        </div>

                        <div class="form-group">
                            <label for="telefono"
       style="<%= errorCampos && telefonoEditar.trim().isEmpty() ? "color: #ff334f;" : "" %>">
    <%= errorCampos && telefonoEditar.trim().isEmpty()
            ? "TELÉFONO *"
            : "Teléfono" %>
</label>
                            <input type="text" id="telefono" name="telefono" required maxlength="20"
       placeholder="Número de teléfono"
       value="<%= telefonoEditar %>">
                        </div>

                        <div class="form-group">
                            <label for="especialidad"
       style="<%= errorCampos && especialidadEditar.trim().isEmpty() ? "color: #ff334f;" : "" %>">
    <%= errorCampos && especialidadEditar.trim().isEmpty()
            ? "ESPECIALIDAD *"
            : "Especialidad" %>
</label>
                            <input type="text" id="especialidad" name="especialidad" required maxlength="100"
       placeholder="Ej. Reparación de placas"
       value="<%= especialidadEditar %>">
                        </div>

                        <div class="form-buttons">

    <button type="submit" class="btn btn-primary">
        <%= idEditar != null ? "ACTUALIZAR TÉCNICO" : "Registrar técnico" %>
    </button>

    <% if (idEditar != null) { %>
        <a href="Tecnicos.jsp" class="btn btn-editar"
   style="text-decoration: none; display: flex; align-items: center; justify-content: center;">
    Cancelar
</a>
    <% } %>

<button type="button" class="btn btn-secondary" id="btnLimpiar">
    Limpiar
</button>

</div>

                    </form>

                </div>
            </div>

            
            <div class="panel">

                <div class="panel-header">
                    <div class="panel-title">Técnicos registrados</div>
                    <div class="panel-tag">Personal del taller</div>
                </div>

                <div class="panel-content">

                    <div class="table-toolbar">
                        <input type="text" id="buscarTecnico" class="search"
       placeholder="Buscar técnico...">

                        
                    </div>

                    <div class="table-container">

                        <table>
                            <thead>
                                <tr>
                                    <th>Nombre</th>
                                    <th>Teléfono</th>
                                    <th>Especialidad</th>
                                    <th>Estado</th>
                                    <th>Acción</th>
                                </tr>
                            </thead>

                         <tbody>

    <%
        String sql = "SELECT * FROM TECNICOS ORDER BY IdTecnico DESC";

        try (java.sql.Connection conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion()) {

            if (conexion != null) {

                java.sql.PreparedStatement ps = conexion.prepareStatement(sql);
                java.sql.ResultSet rs = ps.executeQuery();

                boolean hayRegistros = false;

                while (rs.next()) {
                    hayRegistros = true;
    %>

    <tr>
        <td><%= rs.getString("Nombre") %></td>
        <td><%= rs.getString("Telefono") %></td>
        <td><%= rs.getString("Especialidad") %></td>

        <td>
            <span class="status <%= rs.getBoolean("Estado") ? "status-active" : "status-inactive" %>">
                <%= rs.getBoolean("Estado") ? "Activo" : "Inactivo" %>
            </span>
        </td>

        <td>
<a href="Tecnicos.jsp?editar=<%= rs.getInt("IdTecnico") %>"
   class="btn btn-editar"
   style="display: inline-block; text-decoration: none; margin-bottom: 5px;">
    Editar
</a>
            
<% if (rs.getBoolean("Estado")) { %>

    <form action="TecnicosServlet" method="POST" style="margin: 0;">
        <input type="hidden" name="accion" value="desactivar">
        <input type="hidden" name="id" value="<%= rs.getInt("IdTecnico") %>">

       <button type="submit" class="btn btn-danger">
    Desactivar
</button>
    </form>

<% } else { %>

    <form action="TecnicosServlet" method="POST" style="margin: 0;">
        <input type="hidden" name="accion" value="reactivar">
        <input type="hidden" name="id" value="<%= rs.getInt("IdTecnico") %>">

        <button type="submit" class="btn btn-primary">
            Reactivar
        </button>
    </form>

<% } %>
</td>
    </tr>

    <%
                }

                if (!hayRegistros) {
    %>

    <tr>
        <td colspan="5">
            <div class="empty-state">
                <div class="empty-symbol">⌁</div>
                <p>No hay técnicos registrados.</p>
            </div>
        </td>
    </tr>

    <%
                }

                rs.close();
                ps.close();

            }

        } catch (Exception e) {
            out.println("<tr><td colspan='5'>Error al cargar técnicos.</td></tr>");
            System.err.println("Error al consultar técnicos: " + e.getMessage());
        }
    %>

</tbody>
                        </table>

                    </div>

                </div>
            </div>

        </section>

        <div class="footer">
            FIXCELL · Gestión de reparaciones
        </div>

    </main>

</div>

<script>
    const buscador = document.getElementById("buscarTecnico");

    buscador.addEventListener("input", function () {

        const filtro = buscador.value.toLowerCase();
        const filas = document.querySelectorAll("tbody tr");

        filas.forEach(function (fila) {

            if (fila.cells.length < 2) return;
            const nombre = fila.cells[0].textContent.toLowerCase();

            if (nombre.includes(filtro)) {
                fila.style.display = "";
            } else {
                fila.style.display = "none";
            }

        });

    });
    
const botonLimpiar = document.getElementById("btnLimpiar");

botonLimpiar.addEventListener("click", function () {
    document.getElementById("nombre").value = "";
    document.getElementById("telefono").value = "";
    document.getElementById("especialidad").value = "";

    const alerta = document.querySelector(".panel-content div[style*='background: #35151c']");
    if (alerta) {
        alerta.remove();
    }

    document.querySelectorAll("label").forEach(function (label) {
        label.style.removeProperty("color");
    });
});
</script>    
    
</body>
</html>
