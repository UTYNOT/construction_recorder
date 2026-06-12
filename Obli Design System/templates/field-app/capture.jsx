// templates/field-app/capture.jsx
// Obli AI capture flow — "voice in, RFI out".
//   record → note (edit transcript / append) → Obli fills + searches Procore
//   & email → you review (only Procore-required fields demand input) → preview → send.
// Exports window.ObliCaptureFlow (a React component) for app.jsx to render.
(function () {
  const NS = 'ObliDesignSystem_053ff0';

  function build() {
    const O = window[NS];
    const P = window.ObliFieldParts;
    if (!O || !P || !window.React) return setTimeout(build, 40);

    const { Badge, Icon, Button, IconButton, VoiceButton, Waveform } = O;
    const { PhotoTile } = P;
    const { useState, useEffect, useRef } = React;

    // Procore-REQUIRED to submit an RFI (red asterisks in the New RFI form).
    // Number is auto-suggested by Procore, so it isn't asked here.
    const REQUIRED_FIELDS = [
      { key: 'subject', label: 'Subject', type: 'text', span: 2 },
      { key: 'question', label: 'Question', type: 'area', span: 2 },
      { key: 'dueDate', label: 'Due date', type: 'text' },
      { key: 'rfiManager', label: 'RFI manager', type: 'text' },
      { key: 'assignee', label: 'Assignees', type: 'text', span: 2 },
    ];
    // Everything else is optional in Procore.
    const OPTIONAL_FIELDS = [
      { key: 'location', label: 'Location', type: 'text' },
      { key: 'spec', label: 'Specification', type: 'text' },
      { key: 'drawing', label: 'Drawing number', type: 'text' },
      { key: 'contractor', label: 'Responsible contractor', type: 'text' },
      { key: 'costCode', label: 'Cost code', type: 'text' },
      { key: 'costImpact', label: 'Cost impact', type: 'select', options: ['Yes', 'No', 'TBD'] },
      { key: 'scheduleImpact', label: 'Schedule impact', type: 'select', options: ['Yes', 'No', 'TBD'] },
    ];
    const REQUIRED_KEYS = REQUIRED_FIELDS.map((f) => f.key);

    // src: voice = heard in the note · procore/email = Obli fetched · obli = suggested · missing
    const EXTRACTED = {
      subject:        { v: 'Rebar conflict at north stair landing', src: 'voice' },
      question:       { v: "The #6 verticals from the shear wall land where the embed plate sits at grid C4. Confirm whether to relocate the embed plate or adjust the bar placement before Thursday's pour.", src: 'voice' },
      dueDate:        { v: 'Jun 19, 2026', src: 'obli' },
      rfiManager:     { v: '', src: 'missing' },          // → demo "Find via Procore"
      assignee:       { v: 'Dana Reyes · SEOR', src: 'procore' },
      location:       { v: 'Level 2 · Grid C4', src: 'voice' },
      spec:           { v: '03 30 00 — Cast-in-place Concrete', src: 'procore' },
      drawing:        { v: 'S-204 · Rev 3', src: 'voice' },
      contractor:     { v: 'Northwest Concrete', src: 'email' },
      costCode:       { v: '', src: 'missing' },
      costImpact:     { v: 'TBD', src: 'obli' },
      scheduleImpact: { v: 'Yes', src: 'voice' },
    };

    // What Obli "finds" when you ask it to search Procore + your email.
    const FIND_RESULTS = {
      rfiManager: { v: 'Priya Anand · RFI Manager', src: 'procore', where: 'Procore project directory' },
      costCode:   { v: '03-300 · Concrete', src: 'procore', where: 'Procore budget' },
      contractor: { v: 'Northwest Concrete', src: 'email', where: 'a bid email thread' },
      assignee:   { v: 'Dana Reyes · SEOR', src: 'procore', where: 'Procore directory' },
    };

    const SEG1 = 'North stair landing — rebar conflict at grid C4. The #6 verticals from the shear wall land right where the embed plate sits. Need direction before we pour Thursday.';
    const SEG2 = 'Adding to that — the bars are about three inches off from the plate location. I attached a photo looking down at the landing.';

    const SRC = {
      voice:   { bg: 'var(--success-bg)', fg: 'var(--green-700)', icon: 'mic',  label: 'From note' },
      procore: { bg: 'var(--info-bg)',    fg: 'var(--blue-700)',  icon: 'link', label: 'Procore' },
      email:   { bg: 'var(--info-bg)',    fg: 'var(--blue-700)',  icon: 'inbox', label: 'Email' },
      obli:    { bg: 'var(--success-bg)', fg: 'var(--green-700)', icon: 'check', label: 'Obli' },
      user:    { bg: 'var(--surface-2)',  fg: 'var(--text-secondary)', icon: 'check', label: 'Edited' },
    };

    function SourceChip({ src, required }) {
      const t = src === 'missing'
        ? (required
            ? { bg: 'var(--danger-bg)', fg: 'var(--red-700)', icon: 'alert-triangle', label: 'Required' }
            : { bg: 'var(--surface-2)', fg: 'var(--text-muted)', icon: 'plus', label: 'Optional' })
        : (SRC[src] || SRC.user);
      return (
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: 3, padding: '2px 7px', borderRadius: 'var(--radius-pill)', background: t.bg, color: t.fg, fontFamily: 'var(--font-mono)', fontSize: 9.5, fontWeight: 700, letterSpacing: '0.03em', textTransform: 'uppercase', whiteSpace: 'nowrap' }}>
          <Icon name={t.icon} size={10} color={t.fg} />{t.label}
        </span>
      );
    }

    const inputBase = {
      width: '100%', fontFamily: 'var(--font-sans)', fontSize: 14, color: 'var(--text)',
      background: 'var(--surface)', border: '1px solid var(--border-strong)',
      borderRadius: 'var(--radius-md)', padding: '9px 11px', outline: 'none',
    };

    function EditField({ def, value, src, required, searching, canFind, onChange, onFind }) {
      const monoKeys = ['drawing', 'costCode', 'dueDate'];
      const isMono = monoKeys.includes(def.key);
      return (
        <div style={{ gridColumn: def.span === 2 ? '1 / -1' : 'auto', display: 'flex', flexDirection: 'column', gap: 5 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <span className="obli-label" style={{ fontSize: 9.5 }}>{def.label}{required && <span style={{ color: 'var(--red-500)' }}> *</span>}</span>
            <span style={{ marginLeft: 'auto' }}><SourceChip src={src} required={required} /></span>
          </div>
          {def.type === 'area' ? (
            <textarea value={value} onChange={(e) => onChange(e.target.value)} rows={4} style={{ ...inputBase, resize: 'none', lineHeight: 1.45 }} />
          ) : def.type === 'select' ? (
            <select value={value} onChange={(e) => onChange(e.target.value)} style={{ ...inputBase, appearance: 'none', cursor: 'pointer' }}>
              {def.options.map((o) => <option key={o} value={o}>{o}</option>)}
            </select>
          ) : (
            <input value={value} placeholder={src === 'missing' ? (required ? 'Required — type or let Obli find it' : 'Optional') : ''} onChange={(e) => onChange(e.target.value)}
              style={{ ...inputBase, fontFamily: isMono ? 'var(--font-mono)' : 'var(--font-sans)', fontSize: isMono ? 13 : 14, border: `1px solid ${src === 'missing' && required ? 'var(--red-500)' : 'var(--border-strong)'}` }} />
          )}
          {src === 'missing' && canFind && (
            searching ? (
              <div style={{ display: 'flex', alignItems: 'center', gap: 7, fontSize: 11.5, color: 'var(--blue-700)', fontWeight: 600, padding: '2px 2px' }}>
                <span className="obli-spin" style={{ width: 13, height: 13, borderRadius: '50%', border: '2px solid var(--blue-100)', borderTopColor: 'var(--blue-600)' }} />
                Searching Procore &amp; your email…
              </div>
            ) : (
              <button onClick={onFind} style={{ alignSelf: 'flex-start', display: 'inline-flex', alignItems: 'center', gap: 6, padding: '5px 10px', borderRadius: 'var(--radius-pill)', border: '1px solid var(--blue-100)', background: 'var(--info-bg)', color: 'var(--blue-700)', fontSize: 11.5, fontWeight: 700, cursor: 'pointer' }}>
                <Icon name="search" size={12} color="var(--blue-600)" /> Find via Procore &amp; email
              </button>
            )
          )}
        </div>
      );
    }

    function Steps({ active }) {
      const items = ['Record', 'Review', 'Send'];
      const idx = active === 'record' ? 0 : active === 'preview' ? 2 : 1;
      return (
        <div style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '0 16px 10px' }}>
          {items.map((s, i) => (
            <React.Fragment key={s}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                <span style={{ width: 18, height: 18, borderRadius: '50%', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', fontFamily: 'var(--font-mono)', fontSize: 10, fontWeight: 700, background: i <= idx ? 'var(--n-900)' : 'var(--surface-2)', color: i <= idx ? 'var(--n-25)' : 'var(--text-muted)', border: i <= idx ? 'none' : '1px solid var(--border)' }}>{i < idx ? '✓' : i + 1}</span>
                <span style={{ fontSize: 11.5, fontWeight: 600, color: i === idx ? 'var(--text)' : 'var(--text-muted)' }}>{s}</span>
              </div>
              {i < items.length - 1 && <span style={{ flex: 1, height: 1, background: i < idx ? 'var(--n-700)' : 'var(--border)' }} />}
            </React.Fragment>
          ))}
        </div>
      );
    }

    function TopBar({ title, onClose, onBack }) {
      return (
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '6px 14px 10px' }}>
          {onBack
            ? <IconButton label="Back" variant="ghost" onClick={onBack} style={{ marginLeft: -6 }}><Icon name="chevron-right" size={21} style={{ transform: 'rotate(180deg)' }} /></IconButton>
            : <span style={{ width: 6 }} />}
          <span style={{ fontWeight: 800, fontSize: 17, letterSpacing: '-0.02em' }}>{title}</span>
          <IconButton label="Close" variant="ghost" onClick={onClose} style={{ marginLeft: 'auto', marginRight: -6 }}><Icon name="x" size={20} /></IconButton>
        </div>
      );
    }

    const scrollBody = { flex: 1, overflowY: 'auto', WebkitOverflowScrolling: 'touch', overscrollBehavior: 'contain', scrollBehavior: 'smooth' };

    function CaptureFlow({ onClose, onCreate }) {
      const [step, setStep] = useState('record');   // record | note | analyzing | review | preview
      const [secs, setSecs] = useState(0);
      const [segments, setSegments] = useState([{ id: 1, dur: '0:37', text: SEG1 }]);
      const [appending, setAppending] = useState(false);
      const [kind, setKind] = useState('question'); // question | request
      const [vals, setVals] = useState(() => Object.fromEntries(Object.entries(EXTRACTED).map(([k, o]) => [k, o.v])));
      const [srcs, setSrcs] = useState(() => Object.fromEntries(Object.entries(EXTRACTED).map(([k, o]) => [k, o.src])));
      const [finding, setFinding] = useState({});
      const [photos, setPhotos] = useState(1);
      const photoRef = useRef(null);

      useEffect(() => {
        if (step !== 'record') return;
        const t = setInterval(() => setSecs((s) => s + 1), 1000);
        return () => clearInterval(t);
      }, [step]);
      useEffect(() => {
        if (step !== 'analyzing') return;
        const t = setTimeout(() => setStep('review'), 1500);
        return () => clearTimeout(t);
      }, [step]);

      const mmss = `0:${String(secs).padStart(2, '0')}`;
      const setVal = (k, v) => { setVals((s) => ({ ...s, [k]: v })); setSrcs((c) => ({ ...c, [k]: v.trim() === '' ? 'missing' : 'user' })); };
      const findField = (k) => {
        setFinding((f) => ({ ...f, [k]: true }));
        setTimeout(() => {
          const r = FIND_RESULTS[k];
          if (r) { setVals((s) => ({ ...s, [k]: r.v })); setSrcs((c) => ({ ...c, [k]: r.src })); }
          setFinding((f) => ({ ...f, [k]: false }));
        }, 1400);
      };
      const editSeg = (id, text) => setSegments((s) => s.map((g) => (g.id === id ? { ...g, text } : g)));
      const removeSeg = (id) => setSegments((s) => (s.length > 1 ? s.filter((g) => g.id !== id) : s));
      const addSegment = () => {
        setAppending(true);
        setTimeout(() => {
          setSegments((s) => [...s, { id: Date.now(), dur: '0:14', text: SEG2 }]);
          setPhotos((n) => Math.max(n, 2));
          setAppending(false);
        }, 1400);
      };
      const totalDur = () => {
        const sec = segments.reduce((a, g) => a + (parseInt(g.dur.split(':')[1], 10) || 0) + 60 * (parseInt(g.dur.split(':')[0], 10) || 0), 0);
        return `${Math.floor(sec / 60)}:${String(sec % 60).padStart(2, '0')}`;
      };

      const reqMissing = REQUIRED_KEYS.filter((k) => (vals[k] || '').trim() === '');
      const optFilled = OPTIONAL_FIELDS.filter((d) => (vals[d.key] || '').trim() !== '').length;

      const finish = (mode) => onCreate({
        vals, kind, photos, mode, durationTotal: totalDur(),
        transcript: segments.map((g) => g.text).join(' '),
      });

      const Shell = (children, footer) => (
        <div style={{ position: 'absolute', inset: 0, zIndex: 40, background: 'var(--bg)', display: 'flex', flexDirection: 'column' }}>
          <P.StatusBar />
          {children}
          {footer}
        </div>
      );
      const footerBar = (node) => (
        <div style={{ padding: '12px 16px 22px', background: 'var(--surface)', borderTop: '1px solid var(--border)', boxShadow: '0 -8px 24px color-mix(in srgb, var(--n-950) 6%, transparent)' }}>{node}</div>
      );

      // ---- RECORD ----------------------------------------------------------
      if (step === 'record') {
        return Shell(
          <>
            <TopBar title="New RFI" onClose={onClose} />
            <div style={{ ...scrollBody, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 18, padding: '0 26px' }}>
              <span className="obli-mono" style={{ fontSize: 11, letterSpacing: '0.14em', textTransform: 'uppercase', color: 'var(--red-600)', fontWeight: 700 }}>● Recording</span>
              <Waveform bars={32} live color="var(--red-500)" height={56} barWidth={4} gap={4} />
              <span className="obli-mono" style={{ fontSize: 32, fontWeight: 700, letterSpacing: '0.02em' }}>{mmss}</span>
              <p style={{ margin: 0, textAlign: 'center', fontSize: 14, lineHeight: 1.55, color: 'var(--text-secondary)', maxWidth: 300 }}>
                “{SEG1}”<span style={{ display: 'inline-block', width: 2, height: 15, background: 'var(--red-500)', marginLeft: 3, verticalAlign: 'middle' }} />
              </p>
            </div>
            {footerBar(
              <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 8 }}>
                <VoiceButton recording size={68} onClick={() => setStep('note')} />
                <span className="obli-mono" style={{ fontSize: 10.5, letterSpacing: '0.12em', textTransform: 'uppercase', color: 'var(--text-muted)' }}>Tap to stop</span>
              </div>
            )}
          </>
        );
      }

      // ---- NOTE (edit + append) -------------------------------------------
      if (step === 'note') {
        return Shell(
          <>
            <TopBar title="Voice note" onClose={onClose} onBack={() => { setSecs(0); setStep('record'); }} />
            <Steps active="record" />
            <div style={{ ...scrollBody, padding: '2px 16px 16px', display: 'flex', flexDirection: 'column', gap: 12 }}>
              <p style={{ margin: 0, fontSize: 12.5, color: 'var(--text-muted)', lineHeight: 1.4 }}>Anything Obli misheard? Edit the text right here, delete a segment, or record more to add detail.</p>
              {segments.map((g, i) => (
                <div key={g.id} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', padding: 12, display: 'flex', flexDirection: 'column', gap: 9 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 9 }}>
                    <IconButton variant="solid" size="sm" label="Play" style={{ borderRadius: '50%', width: 30, height: 30, background: 'var(--n-900)' }}><Icon name="play" size={13} color="var(--n-25)" /></IconButton>
                    <span className="obli-label" style={{ fontSize: 9 }}>Segment {i + 1}</span>
                    <Waveform bars={14} color="var(--n-300)" height={18} barWidth={2.5} gap={2.5} seed={g.id % 9 + 2} style={{ flex: 1 }} />
                    <span className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>{g.dur}</span>
                    {segments.length > 1 && (
                      <button onClick={() => removeSeg(g.id)} aria-label="Delete segment" style={{ border: 'none', background: 'transparent', cursor: 'pointer', color: 'var(--text-muted)', padding: 0, display: 'flex' }}><Icon name="x" size={15} /></button>
                    )}
                  </div>
                  <textarea value={g.text} onChange={(e) => editSeg(g.id, e.target.value)} rows={3} style={{ ...inputBase, resize: 'none', fontSize: 13.5, lineHeight: 1.5, border: '1px solid var(--border)', background: 'var(--surface-2)' }} />
                </div>
              ))}
              {appending ? (
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 10, padding: 14, border: '1.5px dashed var(--red-500)', borderRadius: 'var(--radius-lg)', color: 'var(--red-600)' }}>
                  <Waveform bars={12} live color="var(--red-500)" height={20} barWidth={3} gap={3} />
                  <span className="obli-mono" style={{ fontSize: 11.5, fontWeight: 700, letterSpacing: '0.08em', textTransform: 'uppercase' }}>Listening…</span>
                </div>
              ) : (
                <button onClick={addSegment} style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8, padding: 12, border: '1.5px dashed var(--border-strong)', borderRadius: 'var(--radius-lg)', background: 'var(--surface)', cursor: 'pointer', color: 'var(--text-secondary)', fontWeight: 600, fontSize: 13.5 }}>
                  <Icon name="mic" size={16} color="var(--green-600)" /> Record more to add
                </button>
              )}
            </div>
            {footerBar(
              <div style={{ display: 'flex', gap: 10 }}>
                <Button variant="secondary" size="lg" onClick={() => { setSecs(0); setStep('record'); }} style={{ flex: 1 }}>Back</Button>
                <Button variant="primary" size="lg" iconRight={<Icon name="arrow-right" size={17} />} onClick={() => setStep('analyzing')} disabled={appending} style={{ flex: 1.7 }}>Obli, fill it out</Button>
              </div>
            )}
          </>
        );
      }

      // ---- ANALYZING -------------------------------------------------------
      if (step === 'analyzing') {
        return Shell(
          <div style={{ ...scrollBody, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 18, padding: 30 }}>
            <div style={{ position: 'relative', width: 64, height: 64 }}>
              <img src="../../assets/obli-mark.png" alt="" style={{ width: 64, height: 64, borderRadius: 16, background: 'var(--n-950)', padding: 11 }} />
              <span className="obli-spin" style={{ position: 'absolute', inset: -7, borderRadius: 22, border: '2.5px solid transparent', borderTopColor: 'var(--amber-500)' }} />
            </div>
            <div style={{ textAlign: 'center' }}>
              <div style={{ fontWeight: 800, fontSize: 17, letterSpacing: '-0.02em' }}>Obli is filling out your RFI</div>
              <div className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)', marginTop: 5, lineHeight: 1.5 }}>Reading the note · searching<br />Procore &amp; your email</div>
            </div>
          </div>
        );
      }

      // ---- REVIEW ----------------------------------------------------------
      if (step === 'review') {
        const fieldProps = (d, required) => ({
          key: d.key, def: d, value: vals[d.key], src: srcs[d.key], required,
          searching: !!finding[d.key], canFind: !!FIND_RESULTS[d.key],
          onChange: (v) => setVal(d.key, v), onFind: () => findField(d.key),
        });
        const ready = reqMissing.length === 0;
        return Shell(
          <>
            <TopBar title="Review RFI" onClose={onClose} onBack={() => setStep('note')} />
            <Steps active="review" />
            <div style={{ ...scrollBody, padding: '2px 16px 18px', display: 'flex', flexDirection: 'column', gap: 16 }}>
              {/* status banner */}
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '10px 12px', background: ready ? 'var(--success-bg)' : 'var(--warning-bg)', border: `1px solid ${ready ? 'var(--green-100)' : 'var(--amber-200)'}`, borderRadius: 'var(--radius-md)' }}>
                <Icon name={ready ? 'check-circle' : 'alert-triangle'} size={16} color={ready ? 'var(--green-700)' : 'var(--amber-700)'} />
                <span style={{ fontSize: 12.5, fontWeight: 600, color: ready ? 'var(--green-700)' : 'var(--amber-800)' }}>
                  {ready ? 'All required fields ready for Procore' : `${reqMissing.length} required field${reqMissing.length > 1 ? 's' : ''} need you`}
                </span>
              </div>

              {/* editable voice note source */}
              <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', padding: 12 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 7 }}>
                  <Icon name="mic" size={14} color="var(--green-600)" />
                  <span className="obli-label" style={{ fontSize: 9 }}>From your voice note · {segments.length} segment{segments.length > 1 ? 's' : ''}</span>
                  <button onClick={() => setStep('note')} style={{ marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', gap: 4, border: 'none', background: 'transparent', color: 'var(--text-link)', fontWeight: 700, fontSize: 11.5, cursor: 'pointer' }}>
                    Edit <Icon name="chevron-right" size={13} color="var(--text-link)" />
                  </button>
                </div>
                <p style={{ margin: 0, fontSize: 12.5, lineHeight: 1.5, color: 'var(--text-secondary)', display: '-webkit-box', WebkitLineClamp: 2, WebkitBoxOrient: 'vertical', overflow: 'hidden' }}>{segments.map((g) => g.text).join(' ')}</p>
              </div>

              {/* RFI type */}
              <div style={{ display: 'flex', flexDirection: 'column', gap: 7 }}>
                <span className="obli-label" style={{ fontSize: 9.5 }}>RFI type</span>
                <div style={{ display: 'flex', gap: 8 }}>
                  {[['question', 'Question', 'Needs an answer'], ['request', 'Request', 'No answer — log only']].map(([k, t, sub]) => {
                    const on = kind === k;
                    return (
                      <button key={k} onClick={() => setKind(k)} style={{ flex: 1, textAlign: 'left', padding: '10px 12px', borderRadius: 'var(--radius-md)', cursor: 'pointer', background: on ? 'var(--n-900)' : 'var(--surface)', border: `1px solid ${on ? 'var(--n-900)' : 'var(--border-strong)'}` }}>
                        <div style={{ fontWeight: 700, fontSize: 13.5, color: on ? 'var(--n-25)' : 'var(--text)' }}>{t}</div>
                        <div className="obli-mono" style={{ fontSize: 10, color: on ? 'var(--n-400)' : 'var(--text-muted)', marginTop: 2 }}>{sub}</div>
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* REQUIRED */}
              <div style={{ display: 'flex', flexDirection: 'column', gap: 11 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
                  <span className="obli-label" style={{ fontSize: 10, color: 'var(--text)' }}>Needs your input · required by Procore</span>
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '13px 12px', padding: 13, background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
                  <div style={{ gridColumn: '1 / -1', display: 'flex', flexDirection: 'column', gap: 5 }}>
                    <span className="obli-label" style={{ fontSize: 9.5 }}>Number<span style={{ color: 'var(--red-500)' }}> *</span></span>
                    <div className="obli-mono" style={{ fontSize: 13, color: 'var(--text-secondary)', padding: '9px 11px', background: 'var(--surface-2)', border: '1px dashed var(--border-strong)', borderRadius: 'var(--radius-md)' }}>RFI-0429 · auto-assigned by Procore</div>
                  </div>
                  {REQUIRED_FIELDS.map((d) => <EditField {...fieldProps(d, true)} />)}
                </div>
              </div>

              {/* OPTIONAL */}
              <div style={{ display: 'flex', flexDirection: 'column', gap: 11 }}>
                <span className="obli-label" style={{ fontSize: 10, color: 'var(--text-muted)' }}>Obli added · optional ({optFilled})</span>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '13px 12px', padding: 13, background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
                  {OPTIONAL_FIELDS.map((d) => <EditField {...fieldProps(d, false)} />)}
                </div>
              </div>

              {/* photos */}
              <div>
                <div style={{ display: 'flex', alignItems: 'center', marginBottom: 7 }}>
                  <span className="obli-label" style={{ fontSize: 9.5 }}>Attachments</span>
                  <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 10.5, color: 'var(--text-muted)' }}>{photos} photo{photos === 1 ? '' : 's'}</span>
                </div>
                <input ref={photoRef} type="file" accept="image/*" capture="environment" style={{ display: 'none' }} onChange={() => setPhotos((n) => n + 1)} />
                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 7 }}>
                  {Array.from({ length: photos }).map((_, i) => <PhotoTile key={i} label={`IMG_${4100 + i}`} h={64} hue={[210, 28, 150, 40][i % 4]} />)}
                  <button onClick={() => photoRef.current && photoRef.current.click()} style={{ height: 64, borderRadius: 'var(--radius-md)', border: '1.5px dashed var(--border-strong)', background: 'var(--surface-2)', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-secondary)' }}>
                    <Icon name="camera" size={18} />
                  </button>
                </div>
              </div>
            </div>
            {footerBar(
              <div style={{ display: 'flex', gap: 10 }}>
                <Button variant="secondary" size="lg" onClick={() => setStep('note')} style={{ flex: 1 }}>Back</Button>
                <Button variant="primary" size="lg" disabled={!ready} iconRight={ready && <Icon name="arrow-right" size={17} />} onClick={() => setStep('preview')} style={{ flex: 1.7 }}>
                  {ready ? 'Preview' : `${reqMissing.length} required left`}
                </Button>
              </div>
            )}
          </>
        );
      }

      // ---- PREVIEW ---------------------------------------------------------
      const answerType = kind === 'question';
      const rows = [['Number', 'RFI-0429'], ['Due date', vals.dueDate], ['RFI manager', vals.rfiManager], ['Assignees', vals.assignee], ['Location', vals.location], ['Specification', vals.spec], ['Drawing', vals.drawing], ['Responsible', vals.contractor], ['Cost code', vals.costCode || '—'], ['Cost impact', vals.costImpact], ['Schedule impact', vals.scheduleImpact]];
      return Shell(
        <>
          <TopBar title="Preview" onClose={onClose} onBack={() => setStep('review')} />
          <Steps active="preview" />
          <div style={{ ...scrollBody, padding: '2px 16px 18px', display: 'flex', flexDirection: 'column', gap: 14 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
              <Badge tone="amber" dot>Draft</Badge>
              <Badge tone="neutral">{answerType ? 'Question' : 'Request'}</Badge>
              <span style={{ marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', gap: 4, color: 'var(--blue-700)' }}><Icon name="link" size={13} color="var(--blue-600)" /><span className="obli-mono" style={{ fontSize: 11, fontWeight: 600 }}>Procore RFI</span></span>
            </div>
            <div style={{ fontSize: 20, fontWeight: 800, letterSpacing: '-0.025em', lineHeight: 1.2 }}>{vals.subject}</div>
            <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', padding: 13 }}>
              <span className="obli-label" style={{ fontSize: 9, color: 'var(--text-muted)' }}>Question</span>
              <p style={{ margin: '6px 0 0', fontSize: 13.5, lineHeight: 1.5, color: 'var(--text)' }}>{vals.question}</p>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '13px 12px', padding: 13, background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
              {rows.map(([l, v]) => <P.Field key={l} label={l} value={v || '—'} mono={!['RFI manager', 'Assignees', 'Responsible', 'Specification'].includes(l)} />)}
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 9, padding: '10px 13px', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
              <Icon name="mic" size={16} color="var(--green-600)" />
              <span style={{ fontSize: 12.5, color: 'var(--text-secondary)' }}>{segments.length} voice segment{segments.length === 1 ? '' : 's'}</span>
              <span className="obli-mono" style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>{totalDur()}</span>
              <span style={{ marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', gap: 4, color: 'var(--text-muted)' }}><Icon name="camera" size={14} /><span className="obli-mono" style={{ fontSize: 12 }}>{photos}</span></span>
            </div>
          </div>
          {footerBar(
            <div style={{ display: 'flex', gap: 10 }}>
              <Button variant="secondary" size="lg" onClick={() => finish('draft')} style={{ flex: 1 }}>Save draft</Button>
              <Button variant="primary" size="lg" iconLeft={<Icon name="send" size={16} />} onClick={() => finish('open')} style={{ flex: 1.5 }}>{answerType ? 'Send to Procore' : 'Log to Procore'}</Button>
            </div>
          )}
        </>
      );
    }

    window.ObliCaptureFlow = CaptureFlow;
  }

  build();
})();
