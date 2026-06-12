// ui_kits/web/Sidebar.jsx — Obli web dashboard left nav (light)
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Icon, Avatar } = O;

  function NavItem({ icon, label, active, badge }) {
    return (
      <div style={{
        display: 'flex', alignItems: 'center', gap: 11, padding: '9px 12px', borderRadius: 'var(--radius-md)',
        cursor: 'pointer', color: active ? 'var(--text)' : 'var(--text-secondary)',
        background: active ? 'var(--amber-50)' : 'transparent',
        fontWeight: active ? 600 : 500, fontSize: 14,
        boxShadow: active ? 'inset 2px 0 0 var(--amber-500)' : 'none',
      }}>
        <Icon name={icon} size={18} color={active ? 'var(--amber-600)' : 'var(--text-muted)'} />
        {label}
        {badge != null && (
          <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 11, fontWeight: 600, color: active ? 'var(--amber-700)' : 'var(--text-secondary)', background: active ? 'var(--amber-100)' : 'var(--surface-2)', padding: '1px 7px', borderRadius: 999 }}>{badge}</span>
        )}
      </div>
    );
  }

  function Sidebar() {
    return (
      <div style={{ width: 240, flexShrink: 0, background: 'var(--surface)', borderRight: '1px solid var(--border)', display: 'flex', flexDirection: 'column', height: '100%' }}>
        {/* brand */}
        <div style={{ padding: '18px 18px 14px', display: 'flex', alignItems: 'center', gap: 11 }}>
          <span style={{ width: 30, height: 30, borderRadius: 8, background: 'var(--n-950)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
            <img src="../../assets/obli-mark.png" alt="Obli" style={{ width: 20, height: 20 }} />
          </span>
          <span style={{ fontWeight: 800, fontSize: 19, letterSpacing: '-0.03em', color: 'var(--text)' }}>obli</span>
          <Icon name="chevron-down" size={16} color="var(--text-muted)" style={{ marginLeft: 'auto' }} />
        </div>

        {/* project switcher */}
        <div style={{ margin: '0 12px 14px', padding: '10px 12px', borderRadius: 'var(--radius-md)', background: 'var(--surface-2)', border: '1px solid var(--border)', display: 'flex', alignItems: 'center', gap: 10, cursor: 'pointer' }}>
          <span style={{ width: 30, height: 30, borderRadius: 'var(--radius-sm)', background: 'var(--amber-500)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
            <Icon name="building" size={16} color="var(--n-950)" />
          </span>
          <div style={{ lineHeight: 1.2, overflow: 'hidden' }}>
            <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--text)', whiteSpace: 'nowrap' }}>Mercer Tower</div>
            <div className="obli-mono" style={{ fontSize: 10.5, color: 'var(--text-muted)' }}>Procore · linked</div>
          </div>
        </div>

        {/* nav */}
        <div style={{ padding: '0 12px', display: 'flex', flexDirection: 'column', gap: 2 }}>
          <NavItem icon="mic" label="Field log" />
          <NavItem icon="file-text" label="RFIs" active badge="3" />
          <NavItem icon="inbox" label="Submittals" badge="7" />
          <NavItem icon="layout-grid" label="Drawings" />
          <NavItem icon="user" label="Team" />
        </div>

        <div style={{ marginTop: 'auto', padding: 12, display: 'flex', flexDirection: 'column', gap: 2 }}>
          {/* sync card */}
          <div style={{ margin: '0 0 8px', padding: '11px 12px', borderRadius: 'var(--radius-md)', background: 'var(--info-bg)', border: '1px solid var(--blue-100)' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 7, marginBottom: 4 }}>
              <Icon name="sync" size={14} color="var(--blue-600)" />
              <span style={{ fontSize: 12, fontWeight: 600, color: 'var(--blue-700)' }}>Procore sync</span>
              <span style={{ marginLeft: 'auto', width: 7, height: 7, borderRadius: '50%', background: 'var(--green-500)' }} />
            </div>
            <div className="obli-mono" style={{ fontSize: 10.5, color: 'var(--blue-600)' }}>Up to date · 2m ago</div>
          </div>
          <NavItem icon="settings" label="Settings" />
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '8px 12px' }}>
            <Avatar name="Sam Carter" size={30} />
            <div style={{ lineHeight: 1.2 }}>
              <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--text)' }}>Sam Carter</div>
              <div className="obli-mono" style={{ fontSize: 10.5, color: 'var(--text-muted)' }}>Superintendent</div>
            </div>
          </div>
        </div>
      </div>
    );
  }

  window.ObliWeb = window.ObliWeb || {};
  window.ObliWeb.Sidebar = Sidebar;
})();
