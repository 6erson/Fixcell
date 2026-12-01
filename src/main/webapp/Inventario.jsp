<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%!
    private String escapeHtmlAttribute(String value) {
        if (value == null) return "";
        return value.replace("&", "&amp;")
                   .replace("\"", "&quot;")
                   .replace("'", "&#39;")
                   .replace("<", "&lt;")
                   .replace(">", "&gt;");
    }
%>
<%
    if (session.getAttribute("idAdministrador") == null) {
        response.sendRedirect("Login.jsp");
        return;
    }

    String idEditar = request.getParameter("editar");

    if (request.getAttribute("idEditar") != null) {
        idEditar = (String) request.getAttribute("idEditar");
    }

    String codigoEditar = "";

    String nombreEditar = request.getAttribute("nombreIngresado") != null
            ? (String) request.getAttribute("nombreIngresado") : "";

    String descripcionEditar = request.getAttribute("descripcionIngresada") != null
            ? (String) request.getAttribute("descripcionIngresada") : "";

    String categoriaEditar = request.getAttribute("categoriaIngresada") != null
            ? (String) request.getAttribute("categoriaIngresada") : "";

    String precioCompraEditar = request.getAttribute("precioCompraIngresado") != null
            ? (String) request.getAttribute("precioCompraIngresado") : "";

    String precioVentaEditar = request.getAttribute("precioVentaIngresado") != null
            ? (String) request.getAttribute("precioVentaIngresado") : "";

    String stockEditar = request.getAttribute("stockIngresado") != null
            ? (String) request.getAttribute("stockIngresado") : "";

    String stockMinimoEditar = request.getAttribute("stockMinimoIngresado") != null
            ? (String) request.getAttribute("stockMinimoIngresado") : "";

    String imagenEditar = request.getAttribute("imagenIngresada") != null
            ? (String) request.getAttribute("imagenIngresada") : "";

    boolean errorCampos = Boolean.TRUE.equals(request.getAttribute("errorCampos"));
    

    boolean conservarValores = request.getAttribute("nombreIngresado") != null;

    if (idEditar != null && !conservarValores) {
        try (java.sql.Connection conexion = hn.edu.fixcell.conexion.ConexionDB.getConexion()) {

            String sqlEditar = "SELECT * FROM PRODUCTOS WHERE IdProducto = ?";
            java.sql.PreparedStatement psEditar = conexion.prepareStatement(sqlEditar);
            psEditar.setInt(1, Integer.parseInt(idEditar));

            java.sql.ResultSet rsEditar = psEditar.executeQuery();

            if (rsEditar.next()) {
                codigoEditar = rsEditar.getString("CodigoProducto");
                nombreEditar = rsEditar.getString("Nombre");
                descripcionEditar = rsEditar.getString("Descripcion");
                categoriaEditar = String.valueOf(rsEditar.getInt("IdCategoria"));
                precioCompraEditar = String.valueOf(rsEditar.getBigDecimal("PrecioCompra"));
                precioVentaEditar = String.valueOf(rsEditar.getBigDecimal("PrecioVenta"));
                stockEditar = String.valueOf(rsEditar.getInt("Stock"));
                stockMinimoEditar = String.valueOf(rsEditar.getInt("StockMinimo"));
                imagenEditar = rsEditar.getString("Imagen");
            }

            rsEditar.close();
            psEditar.close();

        } catch (Exception e) {
            System.err.println("Error al cargar producto para editar: " + e.getMessage());
        }
    }

    if (descripcionEditar == null) descripcionEditar = "";
    if (imagenEditar == null) imagenEditar = "";
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FIXCELL | Inventario</title>

    
<link rel="stylesheet" href="assets/app.css?v=sesion-3">
<script src="assets/app.js" defer></script>
</head>

<body class="page-inventory">

<div class="layout">

    
    <aside class="sidebar">
        <jsp:include page="Menu.jsp" />
    </aside>

    
    <main class="main">

        <header class="topbar">
            <div>
                <div class="top-label">Administración</div>
                <h1>Gestión de Inventario</h1>
            </div>

            
        </header>

        <div class="section-heading">Registro y control de productos</div>

        <section class="content-grid">

            
            <div class="panel">

                <div class="panel-header">
                    <div class="panel-title">
                        <%= idEditar != null ? "Editar producto" : "Registrar producto" %>
                    </div>
                    <div class="panel-tag">
                        <%= idEditar != null ? "Edición" : "Nuevo producto" %>
                    </div>
                </div>

                <div class="panel-content">

                    <% if (errorCampos) { %>
                        <div class="alert-error">
                            ⚠ Revisa los campos obligatorios y los valores ingresados.
                        </div>
                    <% } %>



                    <form action="InventarioServlet" method="POST">

                        <input type="hidden" name="accion"
                               value="<%= idEditar != null ? "actualizar" : "registrar" %>">

                        <% if (idEditar != null) { %>
                            <input type="hidden" name="id" value="<%= idEditar %>">
                        <% } %>

                       <div class="form-group">
    <label>Código del producto</label>

    <% if (idEditar != null) { %>
        <input type="text" value="<%= codigoEditar %>" readonly>
    <% } else { %>
        <input type="text" value="Se asigna al guardar" readonly>
    <% } %>
</div>

                        <div class="form-group">
                            <label for="nombre">Nombre del producto</label>
                            <input type="text" id="nombre" maxlength="100" required name="nombre"
                                   placeholder="Nombre del producto"
                                   value="<%= nombreEditar %>">
                        </div>

                        <div class="form-group">
                            <label for="categoria">Categoría</label>
                            <select id="categoria" required name="categoria">
                                <option value="">Seleccionar categoría</option>

                                <%
                                    String sqlCategorias = "SELECT IdCategoria, Nombre "
                                            + "FROM CATEGORIAS WHERE Estado = 1 ORDER BY Nombre";

                                    try (java.sql.Connection conexionCategorias =
                                                hn.edu.fixcell.conexion.ConexionDB.getConexion()) {

                                        java.sql.PreparedStatement psCategorias =
                                                conexionCategorias.prepareStatement(sqlCategorias);

                                        java.sql.ResultSet rsCategorias =
                                                psCategorias.executeQuery();

                                        while (rsCategorias.next()) {
                                            String idCategoria = String.valueOf(
                                                    rsCategorias.getInt("IdCategoria"));
                                %>

                                <option value="<%= idCategoria %>"
                                    <%= idCategoria.equals(categoriaEditar) ? "selected" : "" %>>
                                    <%= rsCategorias.getString("Nombre") %>
                                </option>

                                <%
                                        }

                                        rsCategorias.close();
                                        psCategorias.close();

                                    } catch (Exception e) {
                                        System.err.println("Error al cargar categorías: "
                                                + e.getMessage());
                                    }
                                %>
                            </select>
                        </div>

                        <div class="form-group">
                            <label for="descripcion">Descripción</label>
                            <textarea id="descripcion" maxlength="500" name="descripcion"
                                      placeholder="Descripción del producto"><%= descripcionEditar %></textarea>
                        </div>

                        <div class="form-group">
                            <label for="precioCompra">Precio de compra</label>
                            <input type="number" id="precioCompra" required name="precioCompra"
                                   min="0" step="0.01"
                                   placeholder="0.00"
                                   value="<%= precioCompraEditar %>">
                        </div>

                        <div class="form-group">
                            <label for="precioVenta">Precio de venta</label>
                            <input type="number" id="precioVenta" required name="precioVenta"
                                   min="0" step="0.01"
                                   placeholder="0.00"
                                   value="<%= precioVentaEditar %>">
                        </div>

                        <div class="form-group">
                            <label for="stock">Existencias</label>
                            <input type="number" id="stock" required name="stock"
                                   min="0" step="1"
                                   placeholder="0"
                                   value="<%= stockEditar %>">
                        </div>

                        <div class="form-group">
                            <label for="stockMinimo">Stock mínimo</label>
                            <input type="number" id="stockMinimo" required name="stockMinimo"
                                   min="0" step="1"
                                   placeholder="0"
                                   value="<%= stockMinimoEditar %>">
                        </div>

                        <input type="hidden" id="imagen" name="imagen"
                               value="<%= escapeHtmlAttribute(imagenEditar) %>">

                        <input type="hidden" name="visibleCatalogo" value="0">

                        <div class="form-buttons product-form-actions">

                            <button type="submit" class="btn btn-primary">
                                <%= idEditar != null ? "Guardar cambios" : "Registrar producto" %>
                            </button>

                            <% if (idEditar != null) { %>
                                <a href="Inventario.jsp" class="btn btn-editar">
                                    Cancelar
                                </a>
                            <% } %>

                            <button type="reset" id="btnLimpiar" class="btn btn-editar">
                                <%= idEditar != null ? "Restablecer" : "Limpiar" %>
                            </button>

                        </div>

                    </form>

                </div>
            </div>

            
            <div class="panel">

                <div class="panel-header">
                    <div class="panel-title">Productos registrados</div>
                    <div class="panel-tag">Catálogo de productos</div>
                </div>

                <div class="panel-content">

                    <div class="table-toolbar">

                        <input type="text" id="buscarProducto" class="search"
                               placeholder="Buscar código, nombre o categoría...">

                        

                    </div>

                    <div class="table-container">

                        <table>
                            <thead>
                                <tr>
                                    
                                    <th>Código</th>
                                    <th>Producto</th>
                                    <th>Categoría</th>
                                    <th>Precio</th>
                                    <th>Stock</th>
                                    <th>Estado</th>
                                    <th>Acción</th>
                                    
                                </tr>
                            </thead>

                            <tbody>

                                <%
                                    String sqlProductos =
                                            "SELECT P.*, C.Nombre AS NombreCategoria "
                                            + "FROM PRODUCTOS P "
                                            + "INNER JOIN CATEGORIAS C "
                                            + "ON P.IdCategoria = C.IdCategoria "
                                            + "ORDER BY P.IdProducto DESC";

                                    try (java.sql.Connection conexionProductos =
                                                hn.edu.fixcell.conexion.ConexionDB.getConexion()) {

                                        java.sql.PreparedStatement psProductos =
                                                conexionProductos.prepareStatement(sqlProductos);

                                        java.sql.ResultSet rsProductos =
                                                psProductos.executeQuery();

                                        boolean hayProductos = false;

                                        while (rsProductos.next()) {
                                            hayProductos = true;

                                            int stock = rsProductos.getInt("Stock");
                                            int stockMinimo = rsProductos.getInt("StockMinimo");
                                            boolean activoProducto = rsProductos.getBoolean("Estado");
                                            boolean disponible = activoProducto && stock > 0;
                                            boolean stockBajo = stock <= stockMinimo;
                                            String imagenProducto = rsProductos.getString("Imagen");
                                            String nombreProductoImagen = rsProductos.getString("Nombre");
                                            String imagenUrl = request.getContextPath() + "/assets/productos/sin-imagen.svg";
                                            if (imagenProducto != null && !imagenProducto.trim().isEmpty()) {
                                                String rutaImagen = imagenProducto.trim().replace('\\', '/');
                                                if (rutaImagen.startsWith("https://") || rutaImagen.startsWith("http://")) {
                                                    imagenUrl = rutaImagen;
                                                } else if (!rutaImagen.contains(":") && !rutaImagen.contains("..")) {
                                                    if (rutaImagen.startsWith(request.getContextPath() + "/")) {
                                                        imagenUrl = rutaImagen;
                                                    } else {
                                                        imagenUrl = request.getContextPath() + "/" + rutaImagen.replaceFirst("^/+", "");
                                                    }
                                                }
                                            }
                                %>

                                <tr>

                                    

                                    <td class="product-code"><%= rsProductos.getString("CodigoProducto") %></td>

                                    <td><div class="product-identity"><button type="button" class="product-image-button"
                                                aria-label="Ver imagen de <%= escapeHtmlAttribute(nombreProductoImagen) %>"
                                                onclick="openProductImage(this)">
                                            <img src="<%= escapeHtmlAttribute(imagenUrl.replace(" ", "%20")) %>"
                                                 alt="<%= escapeHtmlAttribute(nombreProductoImagen) %>"
                                                 class="product-thumb" width="52" height="52" loading="lazy" decoding="async"
                                                 data-fallback="<%= request.getContextPath() %>/assets/productos/sin-imagen.svg">
                                        </button><span><%= escapeHtmlAttribute(nombreProductoImagen) %></span></div></td>

                                    <td><%= rsProductos.getString("NombreCategoria") %></td>

                                    <td>
                                        <span class="product-price">L. <%= rsProductos.getBigDecimal("PrecioVenta") %></span>
                                    </td>

                                    <td>
                                        <div class="stock-cell">
                                            <span class="stock-number <%= stock == 0 ? "stock-empty" : stockBajo ? "stock-low" : "stock-ok" %>"
                                                  title="Stock mínimo: <%= stockMinimo %> unidades"
                                                  aria-label="<%= stock %> unidades. <%= stock == 0 ? "Agotado" : stockBajo ? "Reponer" : "Stock suficiente" %>. Mínimo <%= stockMinimo %>">
                                                <%= stock == 0 ? "Agotado" : String.valueOf(stock) %>
                                            </span>
                                            <% if (stock > 0 && stockBajo) { %><small class="stock-caption">Reponer</small><% } %>
                                        </div>
                                    </td>

                                    <td>
                                        <% if (disponible) { %>
                                            <span class="status status-active">
                                                Disponible
                                            </span>
                                        <% } else { %>
                                            <span class="status status-inactive">
                                                <%= activoProducto ? "No disponible" : "Inactivo" %>
                                            </span>
                                        <% } %>
                                    </td>

                                    <td>
                                        <div class="actions">
                                            <a href="Inventario.jsp?editar=<%= rsProductos.getInt("IdProducto") %>"
                                               class="btn-editar">
                                                Editar
                                            </a>
                                        </div>
                                    </td>



                                </tr>

                                <%
                                        }

                                        if (!hayProductos) {
                                %>

                                <tr>
                                    <td colspan="7">
                                        <div class="empty-state">
                                            <div class="empty-symbol">⌁</div>
                                            <p>No hay productos registrados.</p>
                                        </div>
                                    </td>
                                </tr>

                                <%
                                        }

                                        rsProductos.close();
                                        psProductos.close();

                                    } catch (Exception e) {
                                        out.println("<tr><td colspan='7'>Error al cargar productos.</td></tr>");
                                        System.err.println("Error al consultar productos: "
                                                + e.getMessage());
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

    
    <dialog id="productImageModal" class="image-modal" aria-labelledby="productImageTitle" onclick="closeProductImage(event)">
        <div class="image-modal-header"><h2 id="productImageTitle">Imagen del producto</h2><button type="button" class="image-modal-close" aria-label="Cerrar imagen" onclick="closeProductImage(event, true)">×</button></div>
        <img id="productImageModalContent" class="image-modal-content" alt="">
    </dialog>


<script>
    const buscador = document.getElementById("buscarProducto");

    buscador.addEventListener("keyup", function () {

        const filtro = buscador.value.toLowerCase();
        const filas = document.querySelectorAll("tbody tr");

        filas.forEach(function (fila) {

            if (fila.cells.length < 4) {
                return;
            }

            const codigo = fila.cells[0].textContent.toLowerCase();
            const nombre = fila.cells[1].textContent.toLowerCase();
            const categoria = fila.cells[2].textContent.toLowerCase();

            const coincide = codigo.includes(filtro)
                    || nombre.includes(filtro)
                    || categoria.includes(filtro);

            fila.style.display = coincide ? "" : "none";

        });

    });

    const botonLimpiar = document.getElementById("btnLimpiar");

    botonLimpiar.closest("form").addEventListener("reset", function () {
        const alertas = document.querySelectorAll(".alert-error");

        alertas.forEach(function (alerta) {
            alerta.remove();
        });

    });

    const modalImagenProducto = document.getElementById("productImageModal");
    const contenidoModalImagen = document.getElementById("productImageModalContent");
    const tituloImagenProducto = document.getElementById("productImageTitle");

    function openProductImage(boton) {
        const miniatura = boton.querySelector("img");
        contenidoModalImagen.src = miniatura.currentSrc || miniatura.src;
        contenidoModalImagen.alt = miniatura.alt;
        tituloImagenProducto.textContent = miniatura.alt;
        modalImagenProducto.showModal();
    }

    function closeProductImage(evento, forzarCerrar) {
        const borde = modalImagenProducto.getBoundingClientRect();
        const fuera = evento.target === modalImagenProducto
            && (evento.clientX < borde.left || evento.clientX > borde.right
                || evento.clientY < borde.top || evento.clientY > borde.bottom);
        if (forzarCerrar || fuera) modalImagenProducto.close();
    }

    modalImagenProducto.addEventListener("close", function () {
        contenidoModalImagen.removeAttribute("src");
    });

</script>

</body>
</html>
