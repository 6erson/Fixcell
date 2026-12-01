package hn.edu.fixcell.servlets;

import hn.edu.fixcell.conexion.ConexionDB;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet(name = "TecnicosServlet", urlPatterns = {"/TecnicosServlet"})
public class TecnicosServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        
        if (request.getSession(false) == null
                || request.getSession(false).getAttribute("idAdministrador") == null) {
            response.sendRedirect(request.getContextPath() + "/Login.jsp");
            return;
        }
        String accion = request.getParameter("accion");

if ("desactivar".equals(accion)) {
    desactivarTecnico(request, response);
    return;
}
if ("reactivar".equals(accion)) {
    reactivarTecnico(request, response);
    return;
}
if ("actualizar".equals(accion)) {
    actualizarTecnico(request, response);
    return;
}

        String nombre = request.getParameter("nombre");
        String telefono = request.getParameter("telefono");
        String especialidad = request.getParameter("especialidad");
      
if (nombre == null || nombre.trim().isEmpty()
        || telefono == null || telefono.trim().isEmpty()
        || especialidad == null || especialidad.trim().isEmpty()) {

    request.setAttribute("errorCampos", true);
    request.setAttribute("nombreIngresado", nombre);
    request.setAttribute("telefonoIngresado", telefono);
    request.setAttribute("especialidadIngresada", especialidad);

    request.getRequestDispatcher("Tecnicos.jsp").forward(request, response);
    return;
}

        String sql = "INSERT INTO TECNICOS (Nombre, Telefono, Especialidad) "
                   + "VALUES (?, ?, ?)";

        try (Connection conexion = ConexionDB.getConexion()) {

            if (conexion == null) {
                response.sendRedirect("Tecnicos.jsp?error=conexion");
                return;
            }

            try (PreparedStatement ps = conexion.prepareStatement(sql)) {

                ps.setString(1, nombre);
                ps.setString(2, telefono);
                ps.setString(3, especialidad);

                ps.executeUpdate();

                response.sendRedirect("Tecnicos.jsp?registro=exito");
            }

        } catch (Exception e) {

            System.err.println("Error al registrar técnico: " + e.getMessage());

            response.sendRedirect("Tecnicos.jsp?error=registro");
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        response.sendRedirect("Tecnicos.jsp");
    }
    
 private void desactivarTecnico(HttpServletRequest request, HttpServletResponse response)
        throws IOException {

    String id = request.getParameter("id");

    String sql = "UPDATE TECNICOS SET Estado = 0 WHERE IdTecnico = ?";

    try (java.sql.Connection conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion()) {

        java.sql.PreparedStatement ps = conexion.prepareStatement(sql);
        ps.setInt(1, Integer.parseInt(id));

        ps.executeUpdate();
        ps.close();

        response.sendRedirect("Tecnicos.jsp");

    } catch (Exception e) {
        System.err.println("Error al desactivar técnico: " + e.getMessage());
        response.sendRedirect("Tecnicos.jsp?error=desactivar");
    }
}
 
 private void reactivarTecnico(HttpServletRequest request, HttpServletResponse response)
        throws IOException {

    String id = request.getParameter("id");

    String sql = "UPDATE TECNICOS SET Estado = 1 WHERE IdTecnico = ?";

    try (Connection conexion = ConexionDB.getConexion()) {

        PreparedStatement ps = conexion.prepareStatement(sql);
        ps.setInt(1, Integer.parseInt(id));

        ps.executeUpdate();
        ps.close();

        response.sendRedirect("Tecnicos.jsp");

    } catch (Exception e) {
        System.err.println("Error al reactivar técnico: " + e.getMessage());
        response.sendRedirect("Tecnicos.jsp?error=reactivar");
    }
}
 private void actualizarTecnico(HttpServletRequest request, HttpServletResponse response)
        throws IOException {

    String id = request.getParameter("id");
    String nombre = request.getParameter("nombre");
    String telefono = request.getParameter("telefono");
    String especialidad = request.getParameter("especialidad");

    String sql = "UPDATE TECNICOS SET Nombre = ?, Telefono = ?, "
               + "Especialidad = ? WHERE IdTecnico = ?";

    try (Connection conexion = ConexionDB.getConexion()) {

        PreparedStatement ps = conexion.prepareStatement(sql);

        ps.setString(1, nombre);
        ps.setString(2, telefono);
        ps.setString(3, especialidad);
        ps.setInt(4, Integer.parseInt(id));

        ps.executeUpdate();
        ps.close();

        response.sendRedirect("Tecnicos.jsp?actualizacion=exito");

    } catch (Exception e) {

        System.err.println("Error al actualizar técnico: " + e.getMessage());

        response.sendRedirect("Tecnicos.jsp?error=actualizar");
    }
}
 
}