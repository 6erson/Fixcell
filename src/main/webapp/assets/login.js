document.addEventListener('DOMContentLoaded', () => {
  const form = document.getElementById('loginForm');
  const transition = document.getElementById('loginTransition');
  const error = document.getElementById('loginError');
  const message = document.getElementById('loginTransitionMessage');
  const shell = document.querySelector('.login-shell');
  const button = form.querySelector('button[type="submit"]');
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  let submitting = false;
  const pause = ms => new Promise(resolve => setTimeout(resolve, ms));

  const restoreForm = () => {
    submitting = false;
    transition.hidden = true;
    transition.classList.remove('is-complete');
    shell.inert = false;
    button.disabled = false;
    form.removeAttribute('aria-busy');
    message.textContent = 'Verificando acceso';
  };
  window.addEventListener('pageshow', restoreForm);

  form.addEventListener('submit', async event => {
    event.preventDefault();
    if (submitting || !form.reportValidity()) return;
    submitting = true;
    const body = new URLSearchParams(new FormData(form));
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 20000);
    error.hidden = true;
    button.disabled = true;
    form.setAttribute('aria-busy', 'true');
    transition.hidden = false;
    shell.inert = true;
    const entrance = pause(reducedMotion.matches ? 0 : 360);
    try {
      const response = await fetch(form.action, {
        method: 'POST',
        credentials: 'same-origin',
        headers: { Accept: 'application/json' },
        body,
        signal: controller.signal,
        cache: 'no-store'
      });
      const result = await response.json();
      if (!response.ok || result.ok !== true) {
        await entrance;
        restoreForm();
        error.textContent = result.error === 1
          ? 'El usuario o la contraseña no son correctos, o la cuenta está inactiva.'
          : 'No pudimos conectar con la base de datos. Comprueba que SQL Server esté iniciado e inténtalo de nuevo.';
        error.hidden = false;
        document.getElementById('contrasena').focus();
        return;
      }
      await entrance;
      message.textContent = 'Acceso confirmado';
      transition.classList.add('is-complete');
      await pause(reducedMotion.matches ? 0 : 280);
      window.location.assign(form.dataset.destination);
    } catch {
      restoreForm();
      error.textContent = 'No pudimos completar el acceso. Comprueba la conexión e inténtalo de nuevo.';
      error.hidden = false;
      document.getElementById('usuario').focus();
    } finally {
      clearTimeout(timeout);
    }
  });
});
