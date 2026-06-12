// ui_kits/mobile/ui.jsx — shared app primitives
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Icon, Avatar } = O;

  // Top app header with project context
  function AppHeader({ title, subtitle, right, onBack }) {
    return (
      <div style={{ padding: '52px 18px 12px', display: 'flex', alignItems: 'center', gap: 11, background: 'var(--surface)', borderBottom: '1px solid var(--border)' }}>
        {onBack ? (
          <button onClick={onBack} style={{ background: 'transparent', border: 'none', cursor: 'pointer', color: 'var(--text-secondary)', display: 'flex', padding: 0, marginRight: 2 }}>
            <Icon name="chevron-down" size={24} style={{ transform: 'rotate(90deg)' }} />
          </button>
        ) : (
          <span style={{ width: 30, height: 30, borderRadius: 8, background: 'var(--n-950)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
            <img src="../../assets/obli-mark.png" alt="Obli" style={{ width: 20, height: 20 }} />
          </span>
        )}
        <div style={{ lineHeight: 1.15, minWidth: 0 }}>
          <div style={{ fontWeight: 800, fontSize: 18, letterSpacing: '-0.02em', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{title}</div>
          {subtitle && <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>{subtitle}</div>}
        </div>
        <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: 8 }}>{right}</div>
      </div>
    );
  }

  // Bottom tab bar — Record | Records
  function TabBar({ tab, onTab }) {
    const tabs = [
      { id: 'record', icon: 'mic', label: 'Record' },
      { id: 'records', icon: 'inbox', label: 'Records' },
    ];
    return (
      <div style={{ display: 'flex', borderTop: '1px solid var(--border)', background: 'var(--surface)', paddingBottom: 18 }}>
        {tabs.map((t) => {
          const active = tab === t.id;
          return (
            <button key={t.id} onClick={() => onTab(t.id)} style={{
              flex: 1, background: 'transparent', border: 'none', cursor: 'pointer',
              display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3, padding: '10px 0 4px',
              color: active ? 'var(--amber-600)' : 'var(--text-muted)',
            }}>
              <Icon name={t.icon} size={22} color={active ? 'var(--amber-600)' : 'var(--text-muted)'} />
              <span style={{ fontSize: 11, fontWeight: active ? 700 : 500 }}>{t.label}</span>
            </button>
          );
        })}
      </div>
    );
  }

  // little "filled by Obli" marker
  function ObliMark({ size = 16 }) {
    return (
      <span title="Filled by Obli" style={{ width: size, height: size, borderRadius: '50%', background: 'var(--amber-500)', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
        <Icon name="check" size={size * 0.66} color="var(--n-950)" strokeWidth={3} />
      </span>
    );
  }

  // tappable select sheet
  function MiniSelect({ value, placeholder, options, onChange, invalid }) {
    const [open, setOpen] = React.useState(false);
    return (
      <div style={{ position: 'relative' }}>
        <button onClick={() => setOpen((o) => !o)} style={{
          width: '100%', height: 44, padding: '0 12px', display: 'flex', alignItems: 'center', gap: 8,
          background: 'var(--surface)', cursor: 'pointer', textAlign: 'left',
          border: `1px solid ${invalid ? 'var(--amber-500)' : 'var(--border-strong)'}`,
          borderRadius: 'var(--radius-md)', boxShadow: invalid ? 'var(--shadow-focus)' : 'none',
          fontFamily: 'var(--font-sans)', fontSize: 15,
          color: value ? 'var(--text)' : 'var(--text-muted)',
        }}>
          <span style={{ flex: 1, minWidth: 0, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{value || placeholder}</span>
          <span style={{ display: 'flex', color: 'var(--text-muted)', flexShrink: 0 }}><Icon name="chevron-down" size={18} /></span>
        </button>
        {open && (
          <div style={{ position: 'absolute', top: 48, left: 0, right: 0, zIndex: 30, background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-md)', boxShadow: 'var(--shadow-lg)', overflow: 'hidden' }}>
            {options.map((opt) => (
              <button key={opt} onClick={() => { onChange(opt); setOpen(false); }} style={{
                width: '100%', textAlign: 'left', padding: '11px 12px', background: 'transparent', border: 'none',
                borderBottom: '1px solid var(--border)', cursor: 'pointer', fontSize: 15, color: 'var(--text)',
                display: 'flex', alignItems: 'center', gap: 8,
              }}>
                {value === opt && <Icon name="check" size={16} color="var(--amber-600)" />}
                <span style={{ marginLeft: value === opt ? 0 : 24 }}>{opt}</span>
              </button>
            ))}
          </div>
        )}
      </div>
    );
  }

  window.ObliApp = window.ObliApp || {};
  Object.assign(window.ObliApp, { AppHeader, TabBar, ObliMark, MiniSelect });
})();
