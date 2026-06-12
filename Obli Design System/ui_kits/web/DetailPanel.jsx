// ui_kits/web/DetailPanel.jsx — RFI detail drawer
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Button, Badge, Tag, Avatar, Icon, Waveform } = O;
  const { ACTIVITY } = window.ObliWeb;

  function Meta({ label, children }) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', gap: 5 }}>
        <span className="obli-label">{label}</span>
        <span style={{ fontSize: 14, color: 'var(--text)' }}>{children}</span>
      </div>
    );
  }

  function DetailPanel({ row, onClose }) {
    const [playing, setPlaying] = React.useState(false);
    if (!row) return null;
    return (
      <div style={{ width: 400, flexShrink: 0, borderLeft: '1px solid var(--border)', background: 'var(--surface)', display: 'flex', flexDirection: 'column', height: '100%' }}>
        {/* header */}
        <div style={{ padding: '18px 22px 16px', borderBottom: '1px solid var(--border)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 12 }}>
            <Badge tone={row.tone} dot>{row.status}</Badge>
            <span className="obli-mono" style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--text-secondary)' }}>{row.id}</span>
            <button onClick={onClose} className="obli-iconbtn" style={{ marginLeft: 'auto', width: 32, height: 32, border: 'none', background: 'transparent', borderRadius: 'var(--radius-md)', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-muted)' }}>
              <Icon name="x" size={18} />
            </button>
          </div>
          <h2 style={{ fontSize: 18, fontWeight: 700, letterSpacing: '-0.02em', lineHeight: 1.3 }}>{row.subject}</h2>
        </div>

        <div style={{ flex: 1, overflow: 'auto', padding: '18px 22px 22px', display: 'flex', flexDirection: 'column', gap: 20 }}>
          {/* voice source */}
          {row.voice && (
            <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '12px 14px', background: 'var(--surface-2)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
              <button onClick={() => setPlaying((p) => !p)} style={{ width: 38, height: 38, borderRadius: '50%', border: 'none', background: 'var(--green-500)', color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', flexShrink: 0 }}>
                <Icon name={playing ? 'pause' : 'play'} size={16} />
              </button>
              <Waveform live={playing} bars={26} seed={4} color="var(--amber-500)" height={28} barWidth={3} gap={3} />
              <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 12, color: 'var(--text-muted)' }}>0:37</span>
            </div>
          )}

          {/* meta grid */}
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 18 }}>
            <Meta label="Location"><Tag icon={<Icon name="map-pin" size={12} />}>{row.loc}</Tag></Meta>
            <Meta label="Spec section"><span className="obli-mono">{row.spec}</span></Meta>
            <Meta label="Assignee"><span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}><Avatar name={row.assignee} size={22} />{row.assignee}</span></Meta>
            <Meta label="Created by"><span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}><Avatar name={row.who} size={22} />{row.who}</span></Meta>
            <Meta label="Priority"><span style={{ fontWeight: 600 }}>{row.priority}</span></Meta>
            <Meta label="Due"><span className="obli-mono">{row.due}</span></Meta>
          </div>

          {/* question */}
          <div>
            <span className="obli-label" style={{ display: 'block', marginBottom: 8 }}>Question</span>
            <p style={{ fontSize: 14, lineHeight: 1.55, color: 'var(--text-secondary)' }}>
              The #5 bars from the shear wall conflict with the stair stringer connection at the north stair landing. Please confirm the revised rebar layout before the scheduled pour.
            </p>
          </div>

          {/* activity */}
          <div>
            <span className="obli-label" style={{ display: 'block', marginBottom: 12 }}>Activity</span>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              {ACTIVITY.map((a, i) => (
                <div key={i} style={{ display: 'flex', gap: 10 }}>
                  <div style={{ width: 7, height: 7, borderRadius: '50%', marginTop: 6, flexShrink: 0, background: a.tone === 'amber' ? 'var(--amber-500)' : a.tone === 'synced' ? 'var(--blue-500)' : 'var(--n-300)' }} />
                  <div style={{ fontSize: 13, lineHeight: 1.4 }}>
                    <span style={{ fontWeight: 600, color: 'var(--text)' }}>{a.who}</span>
                    <span style={{ color: 'var(--text-secondary)' }}> {a.act}</span>
                    <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 2 }}>{a.time}</div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>

        {/* footer */}
        <div style={{ padding: '14px 22px', borderTop: '1px solid var(--border)', display: 'flex', gap: 10 }}>
          <Button variant="secondary" iconLeft={<Icon name="link" size={16} />}>Open in Procore</Button>
          <div style={{ flex: 1 }}><Button variant="primary" block iconLeft={<Icon name="send" size={16} />}>Reply</Button></div>
        </div>
      </div>
    );
  }

  window.ObliWeb = window.ObliWeb || {};
  window.ObliWeb.DetailPanel = DetailPanel;
})();
