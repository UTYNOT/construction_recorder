// ui_kits/web/App.jsx — Obli web dashboard shell
(function () {
  const { Sidebar, RfiTable, DetailPanel, WEB_ROWS } = window.ObliWeb;

  function WebApp() {
    const [selected, setSelected] = React.useState(WEB_ROWS[0]);
    return (
      <div style={{ display: 'flex', height: '100%', width: '100%', background: 'var(--bg)', fontFamily: 'var(--font-sans)' }}>
        <Sidebar />
        <RfiTable rows={WEB_ROWS} selectedId={selected ? selected.id : null} onSelect={setSelected} />
        <DetailPanel row={selected} onClose={() => setSelected(null)} />
      </div>
    );
  }

  window.ObliWeb.App = WebApp;
})();
