(() => {
  const root = document.documentElement;
  const system = window.matchMedia('(prefers-color-scheme: dark)');
  const key = 'theme';
  const valid = value => value === 'light' || value === 'dark';
  let preference;

  try {
    const saved = localStorage.getItem(key);
    if (valid(saved)) preference = saved;
  } catch {
    // Use the system preference when persistent storage is unavailable.
  }

  let toggle;
  function applyTheme() {
    const theme = preference ?? (system.matches ? 'dark' : 'light');
    root.dataset.theme = theme;
    if (toggle) {
      toggle.setAttribute('aria-pressed', String(theme === 'dark'));
      toggle.title = theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode';
    }
  }

  applyTheme();
  system.addEventListener('change', applyTheme);
  window.addEventListener('storage', event => {
    if (event.key === key || event.key === null) {
      preference = valid(event.newValue) ? event.newValue : undefined;
      applyTheme();
    }
  });

  document.addEventListener('DOMContentLoaded', () => {
    const menu = document.querySelector('.mobile-menu');
    menu.addEventListener('click', event => {
      if (event.target.closest('a')) menu.open = false;
    });
    toggle = document.querySelector('.theme-toggle');
    toggle.hidden = false;
    applyTheme();
    toggle.addEventListener('click', () => {
      preference = root.dataset.theme === 'dark' ? 'light' : 'dark';
      try {
        localStorage.setItem(key, preference);
      } catch {
        // The current page can still switch themes.
      }
      applyTheme();
    });
  });
})();
