// templates/field-app/ds-base.js
// One file + one line for consumers to edit: point `base` at this design
// system's root (here ../.. ; in a consuming project, the bound _ds/<folder>).
(() => {
  const base = '../..';
  for (const p of ['styles.css']) {
    const l = document.createElement('link');
    l.rel = 'stylesheet'; l.href = base + '/' + p;
    document.head.appendChild(l);
  }
  const s = document.createElement('script');
  s.src = base + '/_ds_bundle.js';
  s.onerror = () => console.error('ds-base.js: failed to load ' + s.src + ' — point the base line at the bound _ds/<folder> tree relative to this page; in a fresh design system this just means the bundle is not compiled yet');
  document.head.appendChild(s);
})();
