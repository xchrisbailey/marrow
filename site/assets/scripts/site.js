(() => {
  // Click-to-copy buttons for install and CLI snippets
  document.querySelectorAll('[data-copy]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const text = btn.getAttribute('data-copy') || '';
      const label = btn.getAttribute('data-label') || 'Copy';
      const done = () => {
        btn.textContent = 'Copied';
        btn.classList.add('is-copied');
        window.setTimeout(() => {
          btn.textContent = label;
          btn.classList.remove('is-copied');
        }, 1200);
      };
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(done).catch(done);
      } else {
        done();
      }
    });
  });

  // Homepage benchmark metric toggle (Wall Clock vs Peak RSS)
  const benchRoot = document.querySelector('[data-bench-root]');
  if (benchRoot) {
    const buttons = benchRoot.querySelectorAll('[data-bench-mode]');
    const applyMode = (mode) => {
      buttons.forEach((b) => {
        const active = b.getAttribute('data-bench-mode') === mode;
        b.classList.toggle('is-active', active);
        b.setAttribute('aria-pressed', active ? 'true' : 'false');
      });
      benchRoot.querySelectorAll('[data-bench-row]').forEach((row) => {
        const noteEl = row.querySelector('[data-bench-note]');
        if (noteEl) {
          noteEl.textContent = row.getAttribute(mode === 'time' ? 'data-note-time' : 'data-note-rss') || '';
        }
        ['marrow', 'zola', 'hugo'].forEach((tool) => {
          const fill = row.querySelector(`[data-bar="${tool}"]`);
          const val = row.querySelector(`[data-val="${tool}"]`);
          if (fill) {
            const pct = fill.getAttribute(mode === 'time' ? 'data-time-pct' : 'data-rss-pct') || '0';
            fill.style.width = `${pct}%`;
          }
          if (val) {
            val.textContent = val.getAttribute(mode === 'time' ? 'data-time-val' : 'data-rss-val') || '';
          }
        });
      });
    };
    buttons.forEach((btn) => {
      btn.addEventListener('click', () => {
        applyMode(btn.getAttribute('data-bench-mode') || 'time');
      });
    });
  }

  // Mobile docs sidebar toggle
  const navToggle = document.querySelector('[data-nav-toggle]');
  const sidebar = document.querySelector('[data-docs-sidebar]');
  if (navToggle && sidebar) {
    navToggle.addEventListener('click', () => {
      const open = sidebar.classList.toggle('is-open');
      navToggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    sidebar.querySelectorAll('a').forEach((link) => {
      link.addEventListener('click', () => {
        sidebar.classList.remove('is-open');
        navToggle.setAttribute('aria-expanded', 'false');
      });
    });
  }
})();
