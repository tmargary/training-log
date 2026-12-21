// The same controller is included in the early shell and the locale runtime.
// Older HTML may load the locale endpoint without having run the early shell.
(() => {
  if (window.trainingLanguage?.version === 1) return;
  const key = 'training.ui.language';
  const supported = value => value === 'hy' || value === 'en';
  let current = 'en';
  try {
    const saved = localStorage.getItem(key);
    if (supported(saved)) current = saved;
  } catch {}
  function apply() {
    document.documentElement.lang = current;
    document.title = SHELL_MESSAGES.title[current];
  }
  apply();
  window.trainingLanguage = Object.freeze({
    version: 1,
    get current() { return current; },
    select(value) {
      if (!supported(value)) return false;
      current = value;
      apply();
      try { localStorage.setItem(key, value); } catch {}
      return true;
    },
  });
})();
