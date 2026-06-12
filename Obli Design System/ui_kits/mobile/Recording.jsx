// ui_kits/mobile/Recording.jsx — active capture (light)
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Icon, Waveform, VoiceButton } = O;
  const { TRANSCRIPT } = window.ObliApp;

  function Recording({ onStop, onCancel }) {
    const [secs, setSecs] = React.useState(0);
    const [shown, setShown] = React.useState('');
    React.useEffect(() => {
      const t = setInterval(() => setSecs((s) => s + 1), 1000);
      return () => clearInterval(t);
    }, []);
    React.useEffect(() => {
      let i = 0;
      const t = setInterval(() => {
        i += 2; setShown(TRANSCRIPT.slice(0, i));
        if (i >= TRANSCRIPT.length) clearInterval(t);
      }, 45);
      return () => clearInterval(t);
    }, []);
    const mm = String(Math.floor(secs / 60)).padStart(2, '0');
    const ss = String(secs % 60).padStart(2, '0');

    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', background: 'var(--bg)', color: 'var(--text)' }}>
        <div style={{ padding: '52px 20px 0', display: 'flex', alignItems: 'center' }}>
          <button onClick={onCancel} style={{ background: 'transparent', border: 'none', color: 'var(--text-secondary)', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: 6, fontSize: 14, padding: 0 }}>
            <Icon name="x" size={18} /> Cancel
          </button>
          <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: 8 }}>
            <span style={{ width: 9, height: 9, borderRadius: '50%', background: 'var(--red-500)', animation: 'obli-pulse 1.4s var(--ease-out) infinite' }} />
            <span className="obli-mono" style={{ fontSize: 13, color: 'var(--red-600)', letterSpacing: '0.04em', fontWeight: 600 }}>REC</span>
          </div>
        </div>

        <div style={{ padding: '30px 20px 0', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 24 }}>
          <div className="obli-mono" style={{ fontSize: 54, fontWeight: 600, letterSpacing: '-0.02em', fontVariantNumeric: 'tabular-nums' }}>{mm}:{ss}</div>
          <Waveform live bars={32} color="var(--amber-500)" height={66} barWidth={4} gap={4} />
        </div>

        <div style={{ flex: 1, overflow: 'auto', padding: '30px 22px 16px' }}>
          <div className="obli-label" style={{ marginBottom: 10, display: 'flex', alignItems: 'center', gap: 6 }}>
            <Icon name="file-text" size={13} color="var(--text-muted)" /> Live transcript
          </div>
          <p style={{ fontSize: 18, lineHeight: 1.5, color: 'var(--text)' }}>
            {shown}<span style={{ display: 'inline-block', width: 2, height: 20, background: 'var(--amber-500)', marginLeft: 2, verticalAlign: 'middle', animation: 'obli-wave 1s steps(1) infinite' }} />
          </p>
        </div>

        <div style={{ padding: '0 20px 40px', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 16 }}>
          <div style={{ display: 'flex', gap: 8 }}>
            <span style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '4px 10px', borderRadius: 999, background: 'var(--surface-2)', border: '1px solid var(--border)', fontSize: 11, color: 'var(--text-secondary)', fontFamily: 'var(--font-mono)' }}>
              <Icon name="map-pin" size={12} color="var(--amber-600)" /> Grid C4 · auto
            </span>
            <span style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '4px 10px', borderRadius: 999, background: 'var(--surface-2)', border: '1px solid var(--border)', fontSize: 11, color: 'var(--text-secondary)', fontFamily: 'var(--font-mono)' }}>
              <Icon name="hard-hat" size={12} color="var(--amber-600)" /> RFI detected
            </span>
          </div>
          <VoiceButton recording={true} size={78} onClick={() => onStop(`0:${String(Math.max(secs, 5)).padStart(2, '0')}`)} />
          <span className="obli-mono" style={{ fontSize: 11, letterSpacing: '0.1em', textTransform: 'uppercase', color: 'var(--text-muted)' }}>Tap to stop</span>
        </div>
      </div>
    );
  }

  window.ObliApp = window.ObliApp || {};
  window.ObliApp.Recording = Recording;
})();
