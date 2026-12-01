document.addEventListener('DOMContentLoaded', () => {
  document.querySelectorAll('img[data-fallback]').forEach(image => {
    const fallback = () => {
      const source = image.dataset.fallback;
      if (!source) return;
      delete image.dataset.fallback;
      image.src = source;
    };
    image.addEventListener('error', fallback, { once: true });
    if (image.complete && image.naturalWidth === 0) fallback();
  });
  document.querySelectorAll('label:not([for]),.label').forEach((label, index) => {
    const control = label.parentElement.querySelector('input:not([type="hidden"]),select,textarea');
    if (control) {
      if (!control.id) control.id = 'campo-' + index;
      if (label.tagName === 'LABEL') label.htmlFor = control.id;
      else control.setAttribute('aria-label', label.textContent.trim());
    }
  });
  const markRequired = control => {
    const label = control.labels?.[0]
      || (control.previousElementSibling?.classList.contains('label') ? control.previousElementSibling : null);
    if (!label) return;
    label.childNodes.forEach(node => {
      if (node.nodeType === Node.TEXT_NODE) node.textContent = node.textContent.replace(/\s*\*\s*$/, '');
    });
    const marker = label.querySelector('.required-marker');
    if (control.required && !marker) {
      const asterisk = document.createElement('span');
      asterisk.className = 'required-marker';
      asterisk.textContent = '*';
      asterisk.setAttribute('aria-hidden', 'true');
      label.append(asterisk);
    } else if (!control.required) marker?.remove();
  };
  document.querySelectorAll('input:not([type="hidden"]),select,textarea').forEach(markRequired);
  new MutationObserver(changes => changes.forEach(change => markRequired(change.target)))
    .observe(document.body, { subtree: true, attributes: true, attributeFilter: ['required'] });
  document.querySelectorAll('input[id^="buscar"]').forEach(input => {
    if (!input.getAttribute('aria-label')) input.setAttribute('aria-label', input.placeholder || 'Buscar registros');
  });
  document.querySelectorAll('form').forEach(form => form.addEventListener('submit', () => {
    if (form.checkValidity()) form.setAttribute('aria-busy', 'true');
  }));
});
