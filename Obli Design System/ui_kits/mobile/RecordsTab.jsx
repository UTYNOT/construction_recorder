// ui_kits/mobile/RecordsTab.jsx — past recordings + RFI status
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Icon, Badge, Waveform } = O;
  const { AppHeader, STATUS_META } = window.ObliApp;

  function Row({ rec, onOpen }) {
    const meta = STATUS_META[rec.status] || STATUS_META.new;
    const needsSync = rec.status === 'new';
    return (
      <button onClick={() => onOpen(rec)} style={{
        textAlign: 'left', width: '100%', cursor: 'pointer', background: 'var(--surface)',
        border: `1px solid ${needsSync ? 'var(--amber-300)' : 'var(--border)'}`,
        borderRadius: 'var(--radius-lg)', padding: 14, display: 'flex', flexDirection: 'column', gap: 10,
        boxShadow: needsSync ? '0 0 0 3px var(--amber-50)' : 'var(--shadow-xs)',
      }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          <Badge tone={meta.tone} dot>{meta.label}</Badge>
          {rec.rfi && <span className="obli-mono" style={{ fontSize: 12, fontWeight: 600, color: 'var(--text-muted)' }}>{rec.rfi}</span>}
          <span style={{ marginLeft: 'auto', fontSize: 12, color: 'var(--text-muted)' }}>{rec.time}</span>
        </div>
        <div style={{ fontSize: 15, fontWeight: 600, lineHeight: 1.3, letterSpacing: '-0.01em' }}>{rec.title}</div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, color: 'var(--text-muted)' }}>
          <Icon name="mic" size={14} />
          <Waveform bars={11} seed={rec.id.length} color="var(--n-300)" height={16} barWidth={3} gap={2} />
          <span className="obli-mono" style={{ fontSize: 11 }}>{rec.dur}</span>
          {rec.status === 'responded' && (
            <span style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: 5, color: 'var(--green-600)', fontSize: 12, fontWeight: 600 }}>
              <Icon name="check-circle" size={14} /> Answered
            </span>
          )}
          {(rec.status === 'pending' || rec.status === 'submitted') && rec.ballInCourt && (
            <span style={{ marginLeft: 'auto', fontSize: 11.5, color: 'var(--text-secondary)', whiteSpace: 'nowrap', flexShrink: 0, paddingLeft: 8 }}>Ball in court: {rec.ballInCourt}</span>
          )}
          {needsSync && <Icon name="chevron-right" size={18} style={{ marginLeft: 'auto' }} color="var(--amber-600)" />}
        </div>
      </button>
    );
  }

  function RecordsTab({ records, onOpen }) {
    const active = records.filter((r) => r.status !== 'responded');
    const closed = records.filter((r) => r.status === 'responded');
    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', background: 'var(--bg)' }}>
        <AppHeader title="Records" subtitle={`${records.length} voice notes`} right={
          <button style={{ width: 36, height: 36, borderRadius: 'var(--radius-md)', border: '1px solid var(--border)', background: 'var(--surface)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-secondary)', cursor: 'pointer' }}>
            <Icon name="filter" size={17} />
          </button>
        } />
        <div style={{ flex: 1, overflow: 'auto', padding: '14px 18px 24px', display: 'flex', flexDirection: 'column', gap: 10 }}>
          <div className="obli-label" style={{ marginBottom: 2 }}>Active</div>
          {active.map((r) => <Row key={r.id} rec={r} onOpen={onOpen} />)}
          {closed.length > 0 && <div className="obli-label" style={{ marginTop: 10, marginBottom: 2 }}>Closed</div>}
          {closed.map((r) => <Row key={r.id} rec={r} onOpen={onOpen} />)}
        </div>
      </div>
    );
  }

  window.ObliApp = window.ObliApp || {};
  window.ObliApp.RecordsTab = RecordsTab;
})();
