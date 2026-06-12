// ui_kits/mobile/RecordTab.jsx — home / record screen
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Icon, VoiceButton, Avatar, Badge } = O;
  const { AppHeader } = window.ObliApp;

  function RecordTab({ project, onStart, lastSaved, onReview }) {
    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', background: 'var(--bg)' }}>
        <AppHeader
          title="Obli"
          subtitle={`${project.code} · ${project.name}`}
          right={<Avatar name="Sam Carter" size={34} />}
        />

        <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: '0 28px', gap: 0 }}>
          {/* freshly saved note prompt */}
          {lastSaved && (
            <button onClick={onReview} style={{ marginBottom: 36, width: '100%', textAlign: 'left', cursor: 'pointer', background: 'var(--surface)', border: '1px solid var(--amber-300)', borderRadius: 'var(--radius-lg)', padding: 14, boxShadow: '0 0 0 3px var(--amber-50)', display: 'flex', alignItems: 'center', gap: 12 }}>
              <span style={{ width: 38, height: 38, borderRadius: 10, background: 'var(--amber-50)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                <Icon name="file-text" size={18} color="var(--amber-600)" />
              </span>
              <div style={{ minWidth: 0, flex: 1 }}>
                <div style={{ fontSize: 14, fontWeight: 700 }}>Voice note ready to sync</div>
                <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>{lastSaved.dur} · tap to review the RFI</div>
              </div>
              <Icon name="chevron-right" size={20} color="var(--text-muted)" />
            </button>
          )}

          <VoiceButton recording={false} size={132} onClick={onStart} />
          <div style={{ marginTop: 26, textAlign: 'center' }}>
            <div style={{ fontSize: 19, fontWeight: 700, letterSpacing: '-0.02em' }}>Tap to capture</div>
            <div style={{ marginTop: 6, fontSize: 14, color: 'var(--text-secondary)', maxWidth: 240, lineHeight: 1.45 }}>
              Speak what you see. Obli turns it into the right Procore record.
            </div>
          </div>
        </div>

        {/* hint strip */}
        <div style={{ margin: '0 18px 18px', padding: '11px 14px', display: 'flex', alignItems: 'center', gap: 10, background: 'var(--surface-2)', border: '1px solid var(--border)', borderRadius: 'var(--radius-md)' }}>
          <Icon name="mic" size={16} color="var(--text-muted)" />
          <span style={{ fontSize: 12.5, color: 'var(--text-secondary)' }}>"North stair, rebar conflict at grid C4…"</span>
          <Badge tone="amber" style={{ marginLeft: 'auto' }}>RFI</Badge>
        </div>
      </div>
    );
  }

  window.ObliApp = window.ObliApp || {};
  window.ObliApp.RecordTab = RecordTab;
})();
