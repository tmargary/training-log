// Startup text is replaced by live profile and sync state after boot.
window.renderShell = function renderShell() {
  const lang = window.trainingLanguage.current;
  const shell = document.querySelector('.app-shell');
  for (const attr of ['label', 'aria-label', 'title']) {
    for (const node of shell.querySelectorAll('[data-' + attr + ']')) {
      const key = node.getAttribute('data-' + attr);
      const text = SHELL_MESSAGES[key][lang];
      if (attr === 'label') node.textContent = text;
      else node.setAttribute(attr, text);
      if (key === 'loading' || key === 'connecting') {
        node.textContent += '…';
      }
    }
  }
};
window.renderShell();
