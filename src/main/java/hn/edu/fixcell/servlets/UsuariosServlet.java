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
import java.sql.SQLException;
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
@WebServlet(name = "UsuariosServlet", urlPatterns = {"/UsuariosServlet"})
public class UsuariosServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        HttpSession sesion = request.getSession(false);
        if (sesion == null || sesion.getAttribute("idAdministrador") == null) {
            response.sendRedirect(request.getContextPath() + "/Login.jsp");
            return;
        }

        String accion = request.getParameter("accion");
        String idTexto = request.getParameter("id");
        String nombre = request.getParameter("nombre");
        String usuario = request.getParameter("usuario");
        String contrasena = request.getParameter("contrasena");
        String confirmar = request.getParameter("confirmarContrasena");

        try {
            if ("registrar".equals(accion)) {
                registrar(request, response, nombre, usuario, contrasena, confirmar);
            } else if ("actualizar".equals(accion)) {
                actualizar(request, response, idTexto, nombre, usuario, contrasena, confirmar);
            } else if ("desactivar".equals(accion)) {
                cambiarEstado(request, response, idTexto, false);
            } else if ("reactivar".equals(accion)) {
                cambiarEstado(request, response, idTexto, true);
            } else {
                redirigir(request, response);
            }
        } catch (Exception e) {
            System.err.println("Error en UsuariosServlet: " + e.getMessage());
            redirigir(request, response);
        }
    }

    private void registrar(HttpServletRequest request, HttpServletResponse response,
            String nombre, String usuario, String contrasena, String confirmar)
            throws SQLException, IOException {
        if (vacio(nombre) || vacio(usuario) || vacio(contrasena)
                || vacio(confirmar) || !contrasena.equals(confirmar)) {
            redirigir(request, response);
            return;
        }

        String sql = "INSERT INTO ADMINISTRADOR (Usuario, ContrasenaHash, Nombre, Estado) VALUES (?, ?, ?, 1)";
        try (Connection con = ConexionDB.getConexion()) {
            if (usuarioExiste(con, usuario, null)) {
                redirigir(request, response);
                return;
            }
            try (PreparedStatement ps = con.prepareStatement(sql)) {
                ps.setString(1, usuario.trim());
                ps.setString(2, contrasena);
                ps.setString(3, nombre.trim());
                ps.executeUpdate();
            }
        }
        redirigir(request, response);
    }

    private void actualizar(HttpServletRequest request, HttpServletResponse response,
            String idTexto, String nombre, String usuario, String contrasena, String confirmar)
            throws SQLException, IOException {
        int id;
        try {
            id = Integer.parseInt(idTexto);
        } catch (Exception e) {
            redirigir(request, response);
            return;
        }
        if (vacio(nombre) || vacio(usuario)
                || (!vacio(contrasena) && !contrasena.equals(confirmar))) {
            redirigir(request, response);
            return;
        }

        try (Connection con = ConexionDB.getConexion()) {
            if (usuarioExiste(con, usuario, id)) {
                redirigir(request, response);
                return;
            }
            if (vacio(contrasena)) {
                String sql = "UPDATE ADMINISTRADOR SET Nombre = ?, Usuario = ? WHERE IdAdministrador = ?";
                try (PreparedStatement ps = con.prepareStatement(sql)) {
                    ps.setString(1, nombre.trim());
                    ps.setString(2, usuario.trim());
                    ps.setInt(3, id);
                    ps.executeUpdate();
                }
            } else {
                String sql = "UPDATE ADMINISTRADOR SET Nombre = ?, Usuario = ?, ContrasenaHash = ? WHERE IdAdministrador = ?";
                try (PreparedStatement ps = con.prepareStatement(sql)) {
                    ps.setString(1, nombre.trim());
                    ps.setString(2, usuario.trim());
                    ps.setString(3, contrasena);
                    ps.setInt(4, id);
                    ps.executeUpdate();
                }
            }

            Object idSesion = request.getSession(false).getAttribute("idAdministrador");
            if (idSesion != null && Integer.parseInt(idSesion.toString()) == id) {
                request.getSession(false).setAttribute("nombreAdministrador", nombre.trim());
                request.getSession(false).setAttribute("usuario", usuario.trim());
            }
        }
        redirigir(request, response);
    }

    private void cambiarEstado(HttpServletRequest request, HttpServletResponse response,
            String idTexto, boolean activar) throws SQLException, IOException {
        int id;
        try {
            id = Integer.parseInt(idTexto);
        } catch (Exception e) {
            redirigir(request, response);
            return;
        }

        Object idSesion = request.getSession(false).getAttribute("idAdministrador");
        if (!activar && idSesion != null && Integer.parseInt(idSesion.toString()) == id) {
            redirigir(request, response);
            return;
        }

        String sql = "UPDATE ADMINISTRADOR SET Estado = ? WHERE IdAdministrador = ?";
        try (Connection con = ConexionDB.getConexion();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setBoolean(1, activar);
            ps.setInt(2, id);
            ps.executeUpdate();
        }
        redirigir(request, response);
    }

    private boolean usuarioExiste(Connection con, String usuario, Integer idExcluir)
            throws SQLException {
        String sql = "SELECT IdAdministrador FROM ADMINISTRADOR WHERE Usuario = ?";
        if (idExcluir != null) {
            sql += " AND IdAdministrador <> ?";
        }
        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, usuario.trim());
            if (idExcluir != null) {
                ps.setInt(2, idExcluir);
            }
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    private boolean vacio(String valor) {
        return valor == null || valor.trim().isEmpty();
    }

    private void redirigir(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        response.sendRedirect(request.getContextPath() + "/Usuarios.jsp");
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession sesion = request.getSession(false);
        if (sesion == null || sesion.getAttribute("idAdministrador") == null) {
            response.sendRedirect(request.getContextPath() + "/Login.jsp");
            return;
        }

        String editar = request.getParameter("editar");
        if (editar != null && !editar.trim().isEmpty()) {
            try {
                int id = Integer.parseInt(editar);
                String sql = "SELECT Nombre, Usuario FROM ADMINISTRADOR WHERE IdAdministrador = ?";
                try (Connection con = ConexionDB.getConexion();
                     PreparedStatement ps = con.prepareStatement(sql)) {
                    ps.setInt(1, id);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            request.setAttribute("idEditar", id);
                            request.setAttribute("nombreIngresado", rs.getString("Nombre"));
                            request.setAttribute("usuarioIngresado", rs.getString("Usuario"));
                        }
                    }
                }
            } catch (Exception e) {
                System.err.println("Error al cargar usuario para editar: " + e.getMessage());
            }
        }
        request.getRequestDispatcher("/Usuarios.jsp").forward(request, response);
    }
}
