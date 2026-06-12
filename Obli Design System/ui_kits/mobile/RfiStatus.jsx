// ui_kits/mobile/RfiStatus.jsx — submission + response tracking
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Button, Badge, Avatar, Icon, Waveform } = O;
  const { STATUS_META } = window.ObliApp;

  function Submitting({ onDone }) {
    React.useEffect(() => { const t = setTimeout(onDone, 1400); return () => clearTimeout(t); }, []);
    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', background: 'var(--bg)', gap: 18 }}>
        <span style={{ width: 56, height: 56, borderRadius: '50%', border: '3px solid var(--amber-200)', borderTopColor: 'var(--amber-500)', animation: 'obli-spin 0.8s linear infinite' }} />
        <div style={{ fontSize: 16, fontWeight: 700 }}>Submitting to Procore…</div>
        <div className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)' }}>Mercer Tower · RFIs</div>
      </div>
    );
  }

  function Node({ done, current, title, children, last }) {
    return (
      <div style={{ display: 'flex', gap: 14 }}>
        <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
          <span style={{ width: 26, height: 26, borderRadius: '50%', flexShrink: 0, display: 'flex', alignItems: 'center', justifyContent: 'center',
            background: done ? 'var(--green-500)' : current ? 'var(--amber-500)' : 'var(--surface-2)',
            border: done || current ? 'none' : '1px solid var(--border-strong)' }}>
            {done ? <Icon name="check" size={14} color="#fff" strokeWidth={3} />
              : current ? <span style={{ width: 8, height: 8, borderRadius: '50%', background: 'var(--n-950)' }} />
              : null}
          </span>
          {!last && <span style={{ width: 2, flex: 1, minHeight: 26, background: done ? 'var(--green-500)' : 'var(--border)', marginTop: 2 }} />}
        </div>
        <div style={{ paddingBottom: last ? 0 : 20, flex: 1 }}>
          <div style={{ fontSize: 14.5, fontWeight: 600, color: (done || current) ? 'var(--text)' : 'var(--text-muted)' }}>{title}</div>
          {children}
        </div>
      </div>
    );
  }

  function RfiStatus({ rec, justSubmitted, onBack }) {
    const [phase, setPhase] = React.useState(justSubmitted ? 'submitting' : 'done');
    if (phase === 'submitting') return <Submitting onDone={() => setPhase('done')} />;

    const status = justSubmitted ? 'pending' : rec.status;
    const meta = STATUS_META[status];
    const submitted = ['submitted', 'pending', 'responded'].includes(status);
    const responded = status === 'responded';

    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', background: 'var(--bg)' }}>
        <div style={{ padding: '52px 16px 14px', display: 'flex', alignItems: 'center', gap: 8, background: 'var(--surface)', borderBottom: '1px solid var(--border)' }}>
          <button onClick={onBack} style={{ background: 'transparent', border: 'none', cursor: 'pointer', color: 'var(--text-secondary)', display: 'flex', padding: 4 }}>
            <Icon name="chevron-down" size={22} style={{ transform: 'rotate(90deg)' }} />
          </button>
          <div style={{ lineHeight: 1.15 }}>
            <div style={{ fontWeight: 800, fontSize: 17, letterSpacing: '-0.02em' }}>{rec.rfi || 'RFI-0429'}</div>
            <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>Mercer Tower · RFIs</div>
          </div>
          <span style={{ marginLeft: 'auto' }}><Badge tone={meta.tone} dot>{meta.label}</Badge></span>
        </div>

        <div style={{ flex: 1, overflow: 'auto', padding: '18px 20px 30px' }}>
          {justSubmitted && (
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '12px 14px', background: 'var(--success-bg)', border: '1px solid var(--green-100)', borderRadius: 'var(--radius-lg)', marginBottom: 20 }}>
              <Icon name="check-circle" size={20} color="var(--green-600)" />
              <span style={{ fontSize: 13.5, fontWeight: 600, color: 'var(--green-700)' }}>RFI-0429 created in Procore</span>
            </div>
          )}

          <div style={{ fontSize: 17, fontWeight: 700, letterSpacing: '-0.01em', lineHeight: 1.3, marginBottom: 18 }}>{rec.title}</div>

          {/* timeline */}
          <Node done title="Captured from voice note">
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginTop: 8 }}>
              <Icon name="mic" size={13} color="var(--text-muted)" />
              <Waveform bars={14} seed={rec.id.length} color="var(--n-300)" height={14} barWidth={2} gap={2} />
              <span className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>{rec.dur}</span>
            </div>
          </Node>
          <Node done title="Submitted to Procore">
            <div className="obli-mono" style={{ fontSize: 11.5, color: 'var(--text-muted)', marginTop: 3 }}>{rec.time === 'Just now' || justSubmitted ? 'Just now' : rec.time}</div>
          </Node>
          <Node done={responded} current={!responded} title={responded ? 'Response received' : 'Awaiting response'} last>
            {!responded && (
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginTop: 8, padding: '8px 11px', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-md)' }}>
                <span style={{ fontSize: 12, color: 'var(--text-secondary)', whiteSpace: 'nowrap' }}>Ball in court</span>
                <span style={{ marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: 13, fontWeight: 600, whiteSpace: 'nowrap', flexShrink: 0 }}>
                  <Avatar name={rec.ballInCourt || 'Elena Voss'} size={20} />{rec.ballInCourt || 'Elena Voss'}
                </span>
              </div>
            )}
            {responded && (
              <div style={{ marginTop: 10, padding: '12px 13px', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-md)' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 8 }}>
                  <Avatar name={rec.respondedBy || 'Tom Hale'} size={22} />
                  <span style={{ fontSize: 13, fontWeight: 600 }}>{rec.respondedBy || 'Tom Hale'}</span>
                  <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 11, color: 'var(--text-muted)' }}>{rec.time}</span>
                </div>
                <p style={{ fontSize: 13.5, lineHeight: 1.5, color: 'var(--text-secondary)' }}>{rec.response}</p>
              </div>
            )}
          </Node>
        </div>

        <div style={{ padding: '12px 18px 30px', borderTop: '1px solid var(--border)', background: 'var(--surface)', display: 'flex', gap: 10 }}>
          <Button variant="secondary" iconLeft={<Icon name="link" size={16} />}>Open in Procore</Button>
          <div style={{ flex: 1 }}>
            <Button variant="primary" block iconLeft={<Icon name={responded ? 'check' : 'bell'} size={16} />}>
              {responded ? 'Mark closed' : 'Notify ball-in-court'}
            </Button>
          </div>
        </div>
      </div>
    );
  }

  window.ObliApp = window.ObliApp || {};
  window.ObliApp.RfiStatus = RfiStatus;
})();
