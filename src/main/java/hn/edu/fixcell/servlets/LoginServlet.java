/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/JSP_Servlet/Servlet.java to edit this template
 */
package hn.edu.fixcell.servlets;

import hn.edu.fixcell.conexion.ConexionDB;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/**
 *
 * @author Alexander
 */
@WebServlet(name = "LoginServlet", urlPatterns = {"/LoginServlet"})
public class LoginServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String usuario = request.getParameter("usuario");
        usuario = usuario == null ? "" : usuario.trim();
        String contrasena = request.getParameter("contrasena");

        String sql = "SELECT IdAdministrador, Usuario, ContrasenaHash, Nombre, Estado "
                + "FROM ADMINISTRADOR WHERE Usuario = ?";

        try (Connection conexion = ConexionDB.getConexion()) {

            if (conexion == null) {
                responder(request, response, 2);
                return;
            }

            try (PreparedStatement ps = conexion.prepareStatement(sql)) {

                ps.setString(1, usuario);

                try (ResultSet rs = ps.executeQuery()) {

                    if (rs.next()) {

                        String contrasenaBD = rs.getString("ContrasenaHash");
                        boolean estado = rs.getBoolean("Estado");

                        if (contrasena != null && contrasena.equals(contrasenaBD) && estado) {

                            request.getSession();
                            request.changeSessionId();
                            HttpSession sesion = request.getSession();

                            sesion.setAttribute("idAdministrador",
                                    rs.getInt("IdAdministrador"));

                            sesion.setAttribute("usuario",
                                    rs.getString("Usuario"));

                            sesion.setAttribute("nombreAdministrador",
                                    rs.getString("Nombre"));

                            sesion.setAttribute("accesoReciente", true);
                            responder(request, response, 0);

                        } else {

                            responder(request, response, 1);
                        }

                    } else {

                        responder(request, response, 1);
                    }
                }
            }

        } catch (Exception e) {

            System.err.println("Error en el Login: " + e.getMessage());
            responder(request, response, 2);
        }
    }

    private void responder(HttpServletRequest request, HttpServletResponse response, int error)
            throws IOException {
        response.setHeader("Cache-Control", "no-store");
        String aceptar = request.getHeader("Accept");
        if (aceptar != null && aceptar.contains("application/json")) {
            response.setContentType("application/json;charset=UTF-8");
            response.setStatus(error == 0 ? HttpServletResponse.SC_OK
                    : error == 1 ? HttpServletResponse.SC_UNAUTHORIZED
                    : HttpServletResponse.SC_SERVICE_UNAVAILABLE);
            response.getWriter().write("{\"ok\":" + (error == 0) + ",\"error\":" + error + "}");
        } else {
            response.sendRedirect(request.getContextPath()
                    + (error == 0 ? "/Inicio.jsp" : "/Login.jsp?error=" + error));
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        response.sendRedirect(request.getContextPath() + "/Login.jsp");
    }
}