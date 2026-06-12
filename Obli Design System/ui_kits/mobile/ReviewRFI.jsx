// ui_kits/mobile/ReviewRFI.jsx — AI review + submit-to-Procore flow
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Button, Input, Badge, Switch, Icon, Avatar, Waveform } = O;
  const { RFI_FIELDS, ObliMark, MiniSelect } = window.ObliApp;

  // ---- analyzing splash ----
  function Analyzing({ onDone, dur }) {
    const STEPS = ['Transcribing audio', 'Detecting action', 'Matching project data', 'Filling RFI fields'];
    const [step, setStep] = React.useState(0);
    React.useEffect(() => {
      if (step >= STEPS.length) { const t = setTimeout(onDone, 450); return () => clearTimeout(t); }
      const t = setTimeout(() => setStep((s) => s + 1), 620);
      return () => clearTimeout(t);
    }, [step]);
    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', background: 'var(--bg)', padding: '0 36px' }}>
        <span style={{ width: 64, height: 64, borderRadius: 18, background: 'var(--n-950)', display: 'flex', alignItems: 'center', justifyContent: 'center', animation: 'obli-breathe 1.6s var(--ease-standard) infinite' }}>
          <img src="../../assets/obli-mark.png" alt="Obli" style={{ width: 40, height: 40 }} />
        </span>
        <div style={{ marginTop: 22, fontSize: 19, fontWeight: 700, letterSpacing: '-0.02em' }}>Obli is on it</div>
        <Waveform live bars={20} color="var(--amber-500)" height={28} barWidth={3} gap={3} style={{ marginTop: 18 }} />
        <div style={{ marginTop: 26, width: '100%', maxWidth: 260, display: 'flex', flexDirection: 'column', gap: 12 }}>
          {STEPS.map((s, i) => (
            <div key={s} style={{ display: 'flex', alignItems: 'center', gap: 10, opacity: i <= step ? 1 : 0.35, transition: 'opacity var(--dur-base)' }}>
              <span style={{ width: 20, height: 20, borderRadius: '50%', flexShrink: 0, background: i < step ? 'var(--green-500)' : 'var(--surface-2)', border: i < step ? 'none' : '1px solid var(--border-strong)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                {i < step ? <Icon name="check" size={12} color="#fff" strokeWidth={3} /> : i === step ? <span style={{ width: 7, height: 7, borderRadius: '50%', background: 'var(--amber-500)' }} /> : null}
              </span>
              <span style={{ fontSize: 14, color: i <= step ? 'var(--text)' : 'var(--text-muted)', fontWeight: i === step ? 600 : 400, whiteSpace: 'nowrap' }}>{s}</span>
            </div>
          ))}
        </div>
      </div>
    );
  }

  // ---- a read row for AI-filled meta ----
  function MetaRow({ label, value }) {
    return (
      <div style={{ display: 'flex', alignItems: 'flex-start', gap: 10, padding: '10px 0', borderBottom: '1px solid var(--border)' }}>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div className="obli-label" style={{ marginBottom: 3 }}>{label}</div>
          <div style={{ fontSize: 14.5, color: 'var(--text)', lineHeight: 1.35 }}>{value}</div>
        </div>
        <span style={{ marginTop: 14 }}><ObliMark size={15} /></span>
      </div>
    );
  }

  function FieldLabel({ children, req }) {
    return (
      <div style={{ display: 'flex', alignItems: 'center', gap: 5, marginBottom: 6 }}>
        <span className="obli-label" style={{ whiteSpace: 'nowrap' }}>{children}</span>
        {req && <span style={{ color: 'var(--red-500)', fontSize: 12, lineHeight: 1 }}>*</span>}
      </div>
    );
  }

  function Review({ dur, onBack, onSubmit }) {
    const F = RFI_FIELDS;
    const [subject, setSubject] = React.useState(F.subject.value);
    const [rfiManager, setRfiManager] = React.useState('');
    const [contractor, setContractor] = React.useState('');
    const [costCode, setCostCode] = React.useState('');
    const [stage, setStage] = React.useState('');
    const [priv, setPriv] = React.useState(false);

    const missingRequired = (subject ? 0 : 1) + (rfiManager ? 0 : 1);
    const voiceCount = Object.values(F).filter((f) => f.source === 'voice').length;

    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', background: 'var(--bg)' }}>
        {/* header */}
        <div style={{ padding: '52px 16px 12px', display: 'flex', alignItems: 'center', gap: 8, background: 'var(--surface)', borderBottom: '1px solid var(--border)' }}>
          <button onClick={onBack} style={{ background: 'transparent', border: 'none', cursor: 'pointer', color: 'var(--text-secondary)', display: 'flex', padding: 4 }}>
            <Icon name="x" size={20} />
          </button>
          <div style={{ lineHeight: 1.15 }}>
            <div style={{ fontWeight: 800, fontSize: 17, letterSpacing: '-0.02em' }}>Review RFI</div>
            <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>New RFI · Draft</div>
          </div>
          <span style={{ marginLeft: 'auto' }}><Badge tone="amber" dot>Draft</Badge></span>
        </div>

        <div style={{ flex: 1, overflow: 'auto', padding: '14px 18px 150px' }}>
          {/* summary banner */}
          <div style={{ display: 'flex', gap: 11, padding: '13px 14px', background: 'var(--amber-50)', border: '1px solid var(--amber-200)', borderRadius: 'var(--radius-lg)', marginBottom: 18 }}>
            <span style={{ width: 26, height: 26, borderRadius: 7, background: 'var(--n-950)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
              <img src="../../assets/obli-mark.png" alt="Obli" style={{ width: 17, height: 17 }} />
            </span>
            <div style={{ fontSize: 13, lineHeight: 1.45, color: 'var(--amber-900)' }}>
              Obli filled <b>{voiceCount} fields</b> from your {dur} note.{' '}
              {missingRequired > 0
                ? <span><b>{missingRequired} required field{missingRequired > 1 ? 's' : ''}</b> still need{missingRequired > 1 ? '' : 's'} you.</span>
                : <span>All required fields are ready.</span>}
            </div>
          </div>

          {/* audio clip */}
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '11px 14px', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', marginBottom: 20 }}>
            <span style={{ width: 36, height: 36, borderRadius: '50%', background: 'var(--green-500)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
              <Icon name="play" size={15} color="#fff" />
            </span>
            <Waveform bars={24} seed={5} color="var(--amber-500)" height={28} barWidth={3} gap={3} />
            <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 12, color: 'var(--text-muted)' }}>{dur}</span>
          </div>

          {/* REQUEST */}
          <div className="obli-label" style={{ marginBottom: 12, color: 'var(--text-secondary)' }}>Request</div>
          <div style={{ marginBottom: 6 }}>
            <FieldLabel req>Subject</FieldLabel>
            <div style={{ position: 'relative' }}>
              <Input value={subject} onChange={(e) => setSubject(e.target.value)} style={{ paddingRight: 40 }} />
              <span style={{ position: 'absolute', right: 12, top: 14 }}><ObliMark size={16} /></span>
            </div>
          </div>
          <div style={{ marginBottom: 18 }}>
            <FieldLabel req>Question</FieldLabel>
            <div style={{ position: 'relative' }}>
              <textarea defaultValue={F.question.value} rows={5} className="obli-input" style={{ width: '100%', padding: '12px 14px', fontFamily: 'var(--font-sans)', fontSize: 15, lineHeight: 1.5, color: 'var(--text)', background: 'var(--surface)', border: '1px solid var(--border-strong)', borderRadius: 'var(--radius-md)', resize: 'none' }} />
              <span style={{ position: 'absolute', right: 12, top: 12 }}><ObliMark size={16} /></span>
            </div>
          </div>

          {/* NEEDS YOU */}
          <div style={{ border: '1px solid var(--amber-300)', borderRadius: 'var(--radius-lg)', overflow: 'hidden', marginBottom: 20 }}>
            <div style={{ padding: '10px 14px', background: 'var(--amber-50)', display: 'flex', alignItems: 'center', gap: 8, borderBottom: '1px solid var(--amber-200)' }}>
              <Icon name="alert-triangle" size={15} color="var(--amber-700)" />
              <span style={{ fontSize: 13, fontWeight: 700, color: 'var(--amber-900)', whiteSpace: 'nowrap' }}>Needs your input</span>
              <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 11, color: 'var(--amber-700)', whiteSpace: 'nowrap', flexShrink: 0 }}>{rfiManager ? '0 left' : '1 left'}</span>
            </div>
            <div style={{ padding: 14, display: 'flex', flexDirection: 'column', gap: 14, background: 'var(--surface)' }}>
              <div>
                <FieldLabel req>RFI Manager</FieldLabel>
                <MiniSelect value={rfiManager} placeholder="Select a person" options={F.rfiManager.options} onChange={setRfiManager} invalid={!rfiManager} />
              </div>
              <div>
                <FieldLabel>Responsible Contractor</FieldLabel>
                <MiniSelect value={contractor} placeholder="Select a vendor" options={F.contractor.options} onChange={setContractor} />
              </div>
              <div style={{ display: 'flex', gap: 12 }}>
                <div style={{ flex: 1 }}>
                  <FieldLabel>Cost Code</FieldLabel>
                  <MiniSelect value={costCode} placeholder="Select" options={F.costCode.options} onChange={setCostCode} />
                </div>
                <div style={{ flex: 1 }}>
                  <FieldLabel>RFI Stage</FieldLabel>
                  <MiniSelect value={stage} placeholder="Select" options={F.stage.options} onChange={setStage} />
                </div>
              </div>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', paddingTop: 2 }}>
                <span style={{ fontSize: 14, color: 'var(--text)' }}>Private</span>
                <Switch checked={priv} onChange={setPriv} />
              </div>
            </div>
          </div>

          {/* FROM VOICE — details */}
          <div className="obli-label" style={{ marginBottom: 4, color: 'var(--text-secondary)' }}>From your voice note</div>
          <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', padding: '2px 14px', marginBottom: 8 }}>
            <MetaRow label="Number (suggested)" value={F.number.value} />
            <MetaRow label="Due Date" value={F.dueDate.value} />
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '10px 0', borderBottom: '1px solid var(--border)' }}>
              <div style={{ flex: 1 }}>
                <div className="obli-label" style={{ marginBottom: 4 }}>Assignees</div>
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: 7, fontSize: 14.5 }}><Avatar name="Elena Voss" size={22} /> Elena Voss</span>
              </div>
              <ObliMark size={15} />
            </div>
            <MetaRow label="Location" value={F.location.value} />
            <MetaRow label="Specification" value={F.spec.value} />
            <MetaRow label="Drawing Number" value={F.drawing.value} />
            <MetaRow label="Reference" value={F.reference.value} />
            <MetaRow label="Schedule Impact" value={F.schedule.value} />
            <div style={{ display: 'flex', alignItems: 'flex-start', gap: 10, padding: '10px 0' }}>
              <div style={{ flex: 1 }}>
                <div className="obli-label" style={{ marginBottom: 3 }}>Cost Impact</div>
                <div style={{ fontSize: 14.5 }}>{F.cost.value}</div>
              </div>
              <span style={{ marginTop: 4 }}><ObliMark size={15} /></span>
            </div>
          </div>
          <div style={{ fontSize: 11.5, color: 'var(--text-muted)', textAlign: 'center', padding: '4px 0' }}>Tap any field to edit before submitting.</div>
        </div>

        {/* dock */}
        <div style={{ position: 'absolute', bottom: 0, left: 0, right: 0, padding: '14px 18px 30px', background: 'var(--surface)', borderTop: '1px solid var(--border)' }}>
          <Button variant="primary" size="lg" block disabled={missingRequired > 0}
            onClick={() => onSubmit({ rfiManager })}
            iconLeft={<Icon name="arrow-up-right" size={18} />}>
            {missingRequired > 0 ? `Add ${missingRequired} required field${missingRequired > 1 ? 's' : ''}` : 'Accept & submit to Procore'}
          </Button>
        </div>
      </div>
    );
  }

  function ReviewRFI({ dur, onBack, onSubmit }) {
    const [phase, setPhase] = React.useState('analyzing');
    if (phase === 'analyzing') return <Analyzing dur={dur} onDone={() => setPhase('review')} />;
    return <Review dur={dur} onBack={onBack} onSubmit={onSubmit} />;
  }

  window.ObliApp = window.ObliApp || {};
  window.ObliApp.ReviewRFI = ReviewRFI;
})();
