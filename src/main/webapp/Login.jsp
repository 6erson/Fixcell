<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FIXCELL | Iniciar sesión</title>
    <link rel="stylesheet" href="assets/app.css">
    <link rel="stylesheet" href="assets/login.css">
    <script src="assets/app.js" defer></script>
    <script src="assets/login.js" defer></script>
</head>
<body class="login-page">
<main class="login-shell">
    <section class="login-story" aria-label="FIXCELL, gestión del taller">
        <div class="brand"><span class="brand-mark" aria-hidden="true"><span></span><span></span><span></span></span><span><strong>FIXCELL</strong><small>Gestión del taller</small></span></div>
        <div class="login-story-content">
            <div class="login-eyebrow">DEL MOSTRADOR A LA ENTREGA</div>
            <h2>Cada equipo tiene una historia.<br><span>Mantén todo en orden.</span></h2>
            <p>Recepción, diagnóstico, repuestos y entrega. El trabajo de tu taller, en un solo lugar.</p>
            <div class="login-workflow">
                <div class="workflow-heading">El recorrido de una reparación</div>
                <div class="workflow-layout">
                <ol>
                    <li><span class="workflow-number" aria-hidden="true">01</span><div><strong>Recepción</strong><p>Los datos del cliente y su equipo, desde el primer momento.</p></div></li>
                    <li><span class="workflow-number" aria-hidden="true">02</span><div><strong>Reparación</strong><p>Diagnóstico, presupuesto y repuestos en una misma orden.</p></div></li>
                    <li><span class="workflow-number" aria-hidden="true">03</span><div><strong>Entrega</strong><p>Cobro, factura y seguimiento de la garantía.</p></div></li>
                </ol>
                <div class="login-device-art" aria-hidden="true">
                    <svg viewBox="0 0 150 220" focusable="false">
                        <ellipse cx="76" cy="202" rx="47" ry="5" fill="#112c40"/>
                        <g class="login-device-float">
                            <rect x="28" y="13" width="96" height="179" rx="18" fill="#112a3d" stroke="#87a6bd" stroke-width="2"/>
                            <rect x="35" y="20" width="82" height="165" rx="12" fill="#244961"/>
                            <path d="M61 24h30" stroke="#112a3d" stroke-width="5" stroke-linecap="round"/>
                            <g stroke="#ff4861" stroke-width="4"><path d="M52 49v18m7-18v18m7-18v18"/></g>
                            <path d="M52 90h48M52 104h34" stroke="#96b6cc" stroke-width="3" stroke-linecap="round"/>
                            <rect x="49" y="126" width="54" height="30" rx="6" fill="#365e78"/>
                            <path class="login-device-confirm" d="m66 141 6 6 13-14" stroke="#b7dbc9" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
                            <path d="M64 178h24" stroke="#aac3d3" stroke-width="3" stroke-linecap="round"/>
                            <path class="login-device-signal" d="M133 58q14 13 0 26M139 50q22 21 0 42" stroke="#638ba8" stroke-width="2" stroke-linecap="round" fill="none"/>
                        </g>
                    </svg>
                </div>
                </div>
            </div>
        </div>
        <div class="login-story-footer">FIXCELL · Administración y servicio técnico</div>
    </section>
    <section class="login-side" aria-labelledby="login-title">
        <div class="login-card">
            <div class="brand login-mobile-brand"><span class="brand-mark" aria-hidden="true"><span></span><span></span><span></span></span><span><strong>FIXCELL</strong><small>Gestión del taller</small></span></div>
            <div class="login-caption">Acceso al taller</div>
            <h1 id="login-title">Bienvenido de nuevo</h1>
            <p class="subtitle">Ingresa con tu cuenta para continuar con las operaciones del día.</p>
            <% String errorLogin = request.getParameter("error");
               String mensajeLogin = "1".equals(errorLogin) ? "El usuario o la contraseña no son correctos, o la cuenta está inactiva."
                   : "2".equals(errorLogin) ? "No pudimos conectar con la base de datos. Comprueba que SQL Server esté iniciado e inténtalo de nuevo." : ""; %>
            <div id="loginError" class="notice" role="alert" <%= mensajeLogin.isEmpty() ? "hidden" : "" %>><%= mensajeLogin %></div>
            <form id="loginForm" action="<%= request.getContextPath() %>/LoginServlet" method="post" data-destination="<%= request.getContextPath() %>/Inicio.jsp">
                <div class="form-group"><label for="usuario">Usuario</label><input id="usuario" name="usuario" autocomplete="username" placeholder="Tu nombre de usuario" required maxlength="50" autofocus></div>
                <div class="form-group"><label for="contrasena">Contraseña</label><input id="contrasena" name="contrasena" type="password" autocomplete="current-password" placeholder="Tu contraseña" required></div>
                <button class="login-button" type="submit">Iniciar sesión <span aria-hidden="true">→</span></button>
            </form>
            <p class="login-help">¿Necesitas acceso? Solicita tu cuenta al administrador del taller.</p>
        </div>
    </section>
</main>
<div id="loginTransition" class="login-transition" role="status" aria-live="polite" aria-atomic="true" hidden>
    <div class="access-loader">
        <svg class="access-phone" viewBox="0 0 120 180" aria-hidden="true">
            <rect x="23" y="5" width="74" height="159" rx="16" fill="#17364e"/>
            <rect x="29" y="12" width="62" height="145" rx="11" fill="#e4edf3"/>
            <path d="M48 16h24M48 149h24" stroke="#17364e" stroke-width="3" stroke-linecap="round"/>
            <g class="access-bars" fill="#e63c55"><rect x="43" y="62" width="8" height="33"/><rect x="56" y="62" width="8" height="33"/><rect x="69" y="62" width="8" height="33"/></g>
            <path class="access-check" d="m43 79 12 12 24-27" fill="none" stroke="#237557" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
        </svg>
        <div class="access-loading-line" aria-hidden="true"><span></span></div>
        <p id="loginTransitionMessage">Verificando acceso</p>
        <span class="access-loader-note">FIXCELL · Gestión del taller</span>
    </div>
</div>
</body>
</html>
