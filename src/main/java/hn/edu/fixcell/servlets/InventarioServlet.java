/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/JSP_Servlet/Servlet.java to edit this template
 */
package hn.edu.fixcell.servlets;

import hn.edu.fixcell.conexion.ConexionDB;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

/**
 *
 * @author Alexander
 */

@WebServlet(name = "InventarioServlet", urlPatterns = {"/InventarioServlet"})
public class InventarioServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request,
            HttpServletResponse response) throws ServletException, IOException {

        response.sendRedirect("Inventario.jsp");
    }

    @Override
    protected void doPost(HttpServletRequest request,
            HttpServletResponse response) throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession sesion = request.getSession(false);

        if (sesion == null || sesion.getAttribute("idAdministrador") == null) {
            response.sendRedirect("Login.jsp");
            return;
        }

        String accion = request.getParameter("accion");

        if ("desactivar".equals(accion)) {
            desactivarProducto(request, response);
            return;
        }

        if ("reactivar".equals(accion)) {
            reactivarProducto(request, response);
            return;
        }

        if ("actualizar".equals(accion)) {
            actualizarProducto(request, response);
            return;
        }

        registrarProducto(request, response);
    }

    // =====================================================
    // REGISTRAR PRODUCTO
    // =====================================================

    private void registrarProducto(HttpServletRequest request,
            HttpServletResponse response) throws ServletException, IOException {

        String nombre = request.getParameter("nombre");
        String categoria = request.getParameter("categoria");
        String descripcion = request.getParameter("descripcion");
        String precioCompra = request.getParameter("precioCompra");
        String precioVenta = request.getParameter("precioVenta");
        String stock = request.getParameter("stock");
        String stockMinimo = request.getParameter("stockMinimo");
        String imagen = request.getParameter("imagen");
        String visibleCatalogo = request.getParameter("visibleCatalogo");

        // Validar campos vacíos
        if (camposVacios(nombre, categoria, precioCompra,
                precioVenta, stock, stockMinimo)) {

            enviarValores(request, nombre, categoria, descripcion,
                    precioCompra, precioVenta, stock, stockMinimo,
                    imagen, visibleCatalogo);

            request.setAttribute("errorCampos", true);

            request.getRequestDispatcher("Inventario.jsp").forward(request, response);
            return;
        }

        // Validar datos numéricos
        try {
            validarDatos(categoria, precioCompra, precioVenta, stock, stockMinimo);

        } catch (Exception e) {

            enviarValores(request, nombre, categoria, descripcion,
                    precioCompra, precioVenta, stock, stockMinimo,
                    imagen, visibleCatalogo);

            request.setAttribute("errorCampos", true);

            request.getRequestDispatcher("Inventario.jsp").forward(request, response);
            return;
        }

        Connection conexion = null;

        try {

            conexion = ConexionDB.getConexion();
            conexion.setAutoCommit(false);

            // -------------------------------------------------
            // INSERTAR PRODUCTO
            // CodigoProducto es generado automáticamente por SQL
            // -------------------------------------------------

            String sqlInsertar = "INSERT INTO PRODUCTOS "
                    + "(IdCategoria, Nombre, Descripcion, "
                    + "PrecioCompra, PrecioVenta, Stock, StockMinimo, "
                    + "Imagen, VisibleCatalogo, Estado) "
                    + "OUTPUT INSERTED.IdProducto "
                    + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1)";

            int stockInicial = Integer.parseInt(stock.trim());
            int idProductoGenerado;

            try (PreparedStatement ps = conexion.prepareStatement(sqlInsertar)) {

                ps.setInt(1, Integer.parseInt(categoria));
                ps.setString(2, nombre.trim());
                ps.setString(3, descripcion == null ? "" : descripcion.trim());
                ps.setBigDecimal(4, new BigDecimal(precioCompra));
                ps.setBigDecimal(5, new BigDecimal(precioVenta));
                ps.setInt(6, stockInicial);
                ps.setInt(7, Integer.parseInt(stockMinimo));

                if (imagen == null || imagen.trim().isEmpty()) {
                    ps.setNull(8, java.sql.Types.VARCHAR);
                } else {
                    ps.setString(8, imagen.trim());
                }

                ps.setBoolean(9, "1".equals(visibleCatalogo));

                try (ResultSet rs = ps.executeQuery()) {

                    if (rs.next()) {
                        idProductoGenerado = rs.getInt(1);
                    } else {
                        throw new SQLException(
                                "No se pudo recuperar el ID del producto.");
                    }
                }
            }

            // -------------------------------------------------
            // RECUPERAR EL CÓDIGO GENERADO POR SQL SERVER
            // -------------------------------------------------

            String codigoGenerado = null;

            String sqlCodigo = "SELECT CodigoProducto "
                    + "FROM PRODUCTOS WHERE IdProducto = ?";

            try (PreparedStatement psCodigo = conexion.prepareStatement(sqlCodigo)) {

                psCodigo.setInt(1, idProductoGenerado);

                try (ResultSet rsCodigo = psCodigo.executeQuery()) {

                    if (rsCodigo.next()) {
                        codigoGenerado = rsCodigo.getString("CodigoProducto");
                    }
                }
            }

            if (codigoGenerado == null) {
                throw new SQLException(
                        "No se pudo recuperar el código generado.");
            }

            // -------------------------------------------------
            // REGISTRAR MOVIMIENTO DE ENTRADA INICIAL
            // -------------------------------------------------

            if (stockInicial > 0) {

                int idAdministrador = obtenerIdAdministrador(request);

                String sqlMovimiento = "INSERT INTO MOVIMIENTOS_INVENTARIO "
                        + "(IdProducto, IdAdministrador, TipoMovimiento, "
                        + "Cantidad, Motivo, Referencia) "
                        + "VALUES (?, ?, 'ENTRADA', ?, ?, ?)";

                try (PreparedStatement psMovimiento =
                        conexion.prepareStatement(sqlMovimiento)) {

                    psMovimiento.setInt(1, idProductoGenerado);
                    psMovimiento.setInt(2, idAdministrador);
                    psMovimiento.setInt(3, stockInicial);
                    psMovimiento.setString(4, "Stock inicial del producto");
                    psMovimiento.setString(5, codigoGenerado);

                    psMovimiento.executeUpdate();
                }
            }

            // Confirmar transacción
            conexion.commit();

            response.sendRedirect("Inventario.jsp");

        } catch (Exception e) {

            try {
                if (conexion != null) {
                    conexion.rollback();
                }
            } catch (SQLException ex) {
                System.err.println("Error en rollback: " + ex.getMessage());
            }

            e.printStackTrace();

            enviarValores(request, nombre, categoria, descripcion,
                    precioCompra, precioVenta, stock, stockMinimo,
                    imagen, visibleCatalogo);

            request.setAttribute("errorCampos", true);

            request.getRequestDispatcher("Inventario.jsp").forward(request, response);

        } finally {

            try {
                if (conexion != null) {
                    conexion.close();
                }
            } catch (SQLException e) {
                System.err.println("Error al restaurar autocommit: "
                        + e.getMessage());
            }
        }
    }

    // =====================================================
    // ACTUALIZAR PRODUCTO
    // =====================================================

    private void actualizarProducto(HttpServletRequest request,
            HttpServletResponse response) throws ServletException, IOException {

        String id = request.getParameter("id");
        String nombre = request.getParameter("nombre");
        String categoria = request.getParameter("categoria");
        String descripcion = request.getParameter("descripcion");
        String precioCompra = request.getParameter("precioCompra");
        String precioVenta = request.getParameter("precioVenta");
        String stock = request.getParameter("stock");
        String stockMinimo = request.getParameter("stockMinimo");
        String imagen = request.getParameter("imagen");
        String visibleCatalogo = request.getParameter("visibleCatalogo");

        // Validar campos
        if (id == null || id.trim().isEmpty()
                || camposVacios(nombre, categoria, precioCompra,
                        precioVenta, stock, stockMinimo)) {

            enviarValores(request, nombre, categoria, descripcion,
                    precioCompra, precioVenta, stock, stockMinimo,
                    imagen, visibleCatalogo);

            request.setAttribute("idEditar", id);
            request.setAttribute("errorCampos", true);

            request.getRequestDispatcher("Inventario.jsp").forward(request, response);
            return;
        }

        // Validar valores
        try {
            validarDatos(categoria, precioCompra, precioVenta, stock, stockMinimo);

        } catch (Exception e) {

            enviarValores(request, nombre, categoria, descripcion,
                    precioCompra, precioVenta, stock, stockMinimo,
                    imagen, visibleCatalogo);

            request.setAttribute("idEditar", id);
            request.setAttribute("errorCampos", true);

            request.getRequestDispatcher("Inventario.jsp").forward(request, response);
            return;
        }

        Connection conexion = null;

        try {

            conexion = ConexionDB.getConexion();
            conexion.setAutoCommit(false);

            int idProducto = Integer.parseInt(id);
            int nuevoStock = Integer.parseInt(stock);
            int stockAnterior = 0;
            String codigoExistente = null;

            // -------------------------------------------------
            // CONSULTAR STOCK Y CÓDIGO EXISTENTE
            // -------------------------------------------------

            String sqlStockAnterior = "SELECT Stock, CodigoProducto "
                    + "FROM PRODUCTOS WHERE IdProducto = ?";

            try (PreparedStatement psStock =
                    conexion.prepareStatement(sqlStockAnterior)) {

                psStock.setInt(1, idProducto);

                try (ResultSet rs = psStock.executeQuery()) {

                    if (rs.next()) {
                        stockAnterior = rs.getInt("Stock");
                        codigoExistente = rs.getString("CodigoProducto");
                    } else {
                        throw new SQLException("Producto no encontrado.");
                    }
                }
            }

            // -------------------------------------------------
            // ACTUALIZAR PRODUCTO
            // CodigoProducto no se modifica
            // -------------------------------------------------

            String sqlActualizar = "UPDATE PRODUCTOS SET "
                    + "IdCategoria = ?, Nombre = ?, "
                    + "Descripcion = ?, PrecioCompra = ?, PrecioVenta = ?, "
                    + "Stock = ?, StockMinimo = ?, Imagen = ?, "
                    + "VisibleCatalogo = ? "
                    + "WHERE IdProducto = ?";

            try (PreparedStatement ps = conexion.prepareStatement(sqlActualizar)) {

                ps.setInt(1, Integer.parseInt(categoria));
                ps.setString(2, nombre.trim());
                ps.setString(3, descripcion == null ? "" : descripcion.trim());
                ps.setBigDecimal(4, new BigDecimal(precioCompra));
                ps.setBigDecimal(5, new BigDecimal(precioVenta));
                ps.setInt(6, nuevoStock);
                ps.setInt(7, Integer.parseInt(stockMinimo));

                if (imagen == null || imagen.trim().isEmpty()) {
                    ps.setNull(8, java.sql.Types.VARCHAR);
                } else {
                    ps.setString(8, imagen.trim());
                }

                ps.setBoolean(9, "1".equals(visibleCatalogo));
                ps.setInt(10, idProducto);

                ps.executeUpdate();
            }

            // -------------------------------------------------
            // REGISTRAR MOVIMIENTO SI CAMBIÓ EL STOCK
            // -------------------------------------------------

            if (nuevoStock != stockAnterior) {

                int idAdministrador = obtenerIdAdministrador(request);
                int diferencia = Math.abs(nuevoStock - stockAnterior);

                String tipoMovimiento = nuevoStock > stockAnterior
                        ? "AJUSTE_POSITIVO"
                        : "AJUSTE_NEGATIVO";

                String motivo = "Ajuste de inventario por edición de producto";

                String sqlMovimiento = "INSERT INTO MOVIMIENTOS_INVENTARIO "
                        + "(IdProducto, IdAdministrador, TipoMovimiento, "
                        + "Cantidad, Motivo, Referencia) "
                        + "VALUES (?, ?, ?, ?, ?, ?)";

                try (PreparedStatement psMovimiento =
                        conexion.prepareStatement(sqlMovimiento)) {

                    psMovimiento.setInt(1, idProducto);
                    psMovimiento.setInt(2, idAdministrador);
                    psMovimiento.setString(3, tipoMovimiento);
                    psMovimiento.setInt(4, diferencia);
                    psMovimiento.setString(5, motivo);
                    psMovimiento.setString(6, codigoExistente);

                    psMovimiento.executeUpdate();
                }
            }

            // Confirmar transacción
            conexion.commit();

            response.sendRedirect("Inventario.jsp");

        } catch (Exception e) {

            try {
                if (conexion != null) {
                    conexion.rollback();
                }
            } catch (SQLException ex) {
                System.err.println("Error en rollback: " + ex.getMessage());
            }

            e.printStackTrace();

            enviarValores(request, nombre, categoria, descripcion,
                    precioCompra, precioVenta, stock, stockMinimo,
                    imagen, visibleCatalogo);

            request.setAttribute("idEditar", id);
            request.setAttribute("errorCampos", true);

            request.getRequestDispatcher("Inventario.jsp").forward(request, response);

        } finally {

            try {
                if (conexion != null) {
                    conexion.close();
                }
            } catch (SQLException e) {
                System.err.println("Error al restaurar autocommit: "
                        + e.getMessage());
            }
        }
    }

    // =====================================================
    // DESACTIVAR PRODUCTO
    // =====================================================

    private void desactivarProducto(HttpServletRequest request,
            HttpServletResponse response) throws IOException {

        String id = request.getParameter("id");

        String sql = "UPDATE PRODUCTOS SET Estado = 0 WHERE IdProducto = ?";

        try (Connection conexion = ConexionDB.getConexion()) {

            try (PreparedStatement ps = conexion.prepareStatement(sql)) {

                ps.setInt(1, Integer.parseInt(id));
                ps.executeUpdate();
            }

            response.sendRedirect("Inventario.jsp");

        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect("Inventario.jsp");
        }
    }

    // =====================================================
    // REACTIVAR PRODUCTO
    // =====================================================

    private void reactivarProducto(HttpServletRequest request,
            HttpServletResponse response) throws IOException {

        String id = request.getParameter("id");

        String sql = "UPDATE PRODUCTOS SET Estado = 1 WHERE IdProducto = ?";

        try (Connection conexion = ConexionDB.getConexion()) {

            try (PreparedStatement ps = conexion.prepareStatement(sql)) {

                ps.setInt(1, Integer.parseInt(id));
                ps.executeUpdate();
            }

            response.sendRedirect("Inventario.jsp");

        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect("Inventario.jsp");
        }
    }

    // =====================================================
    // VALIDACIONES
    // =====================================================

    private boolean camposVacios(String nombre, String categoria,
            String precioCompra, String precioVenta, String stock,
            String stockMinimo) {

        return nombre == null || nombre.trim().isEmpty()
                || categoria == null || categoria.trim().isEmpty()
                || precioCompra == null || precioCompra.trim().isEmpty()
                || precioVenta == null || precioVenta.trim().isEmpty()
                || stock == null || stock.trim().isEmpty()
                || stockMinimo == null || stockMinimo.trim().isEmpty();
    }

    private void validarDatos(String categoria, String precioCompra,
            String precioVenta, String stock, String stockMinimo) {

        int idCategoria = Integer.parseInt(categoria);
        BigDecimal compra = new BigDecimal(precioCompra);
        BigDecimal venta = new BigDecimal(precioVenta);
        int cantidad = Integer.parseInt(stock);
        int minimo = Integer.parseInt(stockMinimo);

        if (idCategoria <= 0
                || compra.compareTo(BigDecimal.ZERO) < 0
                || venta.compareTo(BigDecimal.ZERO) < 0
                || cantidad < 0
                || minimo < 0) {

            throw new IllegalArgumentException("Valores no válidos.");
        }
    }

    // =====================================================
    // RECUPERAR ID DEL ADMINISTRADOR
    // =====================================================

    private int obtenerIdAdministrador(HttpServletRequest request) {

        HttpSession sesion = request.getSession(false);

        Object valor = sesion.getAttribute("idAdministrador");

        if (valor instanceof Integer) {
            return (Integer) valor;
        }

        return Integer.parseInt(valor.toString());
    }

    // =====================================================
    // CONSERVAR VALORES DEL FORMULARIO
    // =====================================================

    private void enviarValores(HttpServletRequest request,
            String nombre, String categoria, String descripcion,
            String precioCompra, String precioVenta, String stock,
            String stockMinimo, String imagen, String visibleCatalogo) {

        request.setAttribute("nombreIngresado", nombre);
        request.setAttribute("categoriaIngresada", categoria);
        request.setAttribute("descripcionIngresada", descripcion);
        request.setAttribute("precioCompraIngresado", precioCompra);
        request.setAttribute("precioVentaIngresado", precioVenta);
        request.setAttribute("stockIngresado", stock);
        request.setAttribute("stockMinimoIngresado", stockMinimo);
        request.setAttribute("imagenIngresada", imagen);
        request.setAttribute("visibleIngresado", "1".equals(visibleCatalogo));
    }
}