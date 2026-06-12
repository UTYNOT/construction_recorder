// templates/field-app/app.jsx
// Obli field app — multi-screen interactive prototype.
// Flow: Login (one-time) → Projects → Field log → RFI detail / Voice capture.
(function () {
  const NS = 'ObliDesignSystem_053ff0';

  function ready() {
    const O = window[NS];
    const P = window.ObliFieldParts;
    if (!O || !P || !window.ObliCaptureFlow) return setTimeout(ready, 40);
    mount(O, P);
  }

  function mount(O, P) {
    const { Badge, Tag, Icon, Avatar, Button, IconButton, Input, Switch, VoiceButton, Waveform } = O;
    const { PROJECTS, RFIS, PhotoTile, SyncStrip, Field, AuthButton, StatusBar, Toast } = P;
    const CaptureFlow = window.ObliCaptureFlow;
    const { useState, useEffect, useRef } = React;

    const AUTH_KEY = 'obli_authed_v1';

    // ===== Small layout shells =============================================
    function Header({ title, sub, onBack, right, dark }) {
      return (
        <div style={{ display: 'flex', alignItems: 'center', gap: 11, padding: '6px 16px 12px', flexShrink: 0 }}>
          {onBack && (
            <IconButton label="Back" variant="ghost" size="md" onClick={onBack} style={{ marginLeft: -8 }}>
              <Icon name="chevron-right" size={22} style={{ transform: 'rotate(180deg)' }} color={dark ? 'var(--n-200)' : 'var(--text-secondary)'} />
            </IconButton>
          )}
          <div style={{ lineHeight: 1.12, minWidth: 0, flex: 1 }}>
            <div style={{ fontWeight: 800, fontSize: 19, letterSpacing: '-0.025em', color: dark ? 'var(--n-25)' : 'var(--text)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{title}</div>
            {sub && <div className="obli-mono" style={{ fontSize: 11, color: dark ? 'var(--n-400)' : 'var(--text-muted)' }}>{sub}</div>}
          </div>
          {right && <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: 6 }}>{right}</div>}
        </div>
      );
    }

    const scrollBody = { flex: 1, overflowY: 'auto', WebkitOverflowScrolling: 'touch' };

    // ===== Login (one-time) ================================================
    function Login({ onAuthed }) {
      const [user, setUser] = useState('');
      const [pw, setPw] = useState('');
      return (
        <div style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
          <StatusBar />
          <div style={{ ...scrollBody, padding: '0 26px', display: 'flex', flexDirection: 'column' }}>
            <div style={{ paddingTop: 46, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 14 }}>
              <img src="../../assets/obli-mark.png" alt="Obli" style={{ width: 56, height: 56, borderRadius: 14, background: 'var(--n-950)', padding: 9 }} />
              <div style={{ textAlign: 'center', lineHeight: 1.15 }}>
                <div style={{ fontWeight: 800, fontSize: 26, letterSpacing: '-0.03em' }}>Obli</div>
                <div className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)', marginTop: 3, letterSpacing: '0.02em' }}>Voice in, RFI out.</div>
              </div>
            </div>

            <div style={{ marginTop: 36, display: 'flex', flexDirection: 'column', gap: 14 }}>
              <Input label="Username" placeholder="you@company.com" value={user} onChange={(e) => setUser(e.target.value)} iconLeft={<Icon name="user" size={17} />} size="lg" />
              <Input label="Password" type="password" placeholder="••••••••" value={pw} onChange={(e) => setPw(e.target.value)} size="lg" />
              <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: -4 }}>
                <span className="obli-mono" style={{ fontSize: 11.5, color: 'var(--text-link)', cursor: 'pointer' }}>Forgot password?</span>
              </div>
              <Button variant="primary" size="lg" block onClick={onAuthed} style={{ marginTop: 2 }}>Log in</Button>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: 12, margin: '24px 0 18px' }}>
              <div style={{ flex: 1, height: 1, background: 'var(--border)' }} />
              <span className="obli-label" style={{ fontSize: 9.5, color: 'var(--text-muted)' }}>or continue with</span>
              <div style={{ flex: 1, height: 1, background: 'var(--border)' }} />
            </div>

            <div style={{ display: 'flex', flexDirection: 'column', gap: 11 }}>
              <AuthButton brand="google" onClick={onAuthed} />
              <AuthButton brand="procore" onClick={onAuthed} />
            </div>

            <p style={{ marginTop: 'auto', paddingTop: 26, paddingBottom: 22, fontSize: 11, lineHeight: 1.5, color: 'var(--text-muted)', textAlign: 'center' }}>
              By continuing you agree to Obli's Terms and acknowledge the Privacy Policy. Procore data stays in your company workspace.
            </p>
          </div>
        </div>
      );
    }

    // ===== Projects picker =================================================
    function Projects({ onOpen, onSettings }) {
      const [q, setQ] = useState('');
      const list = PROJECTS.filter((p) => p.name.toLowerCase().includes(q.toLowerCase()));
      const accentFor = (p) => (p.open > 0 ? 'var(--red-500)' : 'var(--green-500)');
      return (
        <div style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
          <StatusBar />
          <Header
            title="Projects"
            sub="Sam Carter · 3 active"
            right={<IconButton label="Account" variant="ghost" onClick={onSettings}><Icon name="settings" size={20} /></IconButton>}
          />
          <div style={{ ...scrollBody, padding: '0 16px 24px', display: 'flex', flexDirection: 'column', gap: 12 }}>
            <Input placeholder="Search projects" value={q} onChange={(e) => setQ(e.target.value)} iconLeft={<Icon name="search" size={17} />} />
            {list.map((p) => (
              <div key={p.id} onClick={() => onOpen(p.id)} className="obli-card obli-card--interactive"
                style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderLeft: `3px solid ${accentFor(p)}`, borderRadius: 'var(--radius-lg)', padding: 14, cursor: 'pointer', boxShadow: 'var(--shadow-xs)', display: 'flex', flexDirection: 'column', gap: 11 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 11 }}>
                  <div style={{ width: 40, height: 40, borderRadius: 'var(--radius-md)', background: 'var(--surface-2)', border: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                    <Icon name="building" size={20} color="var(--text-secondary)" />
                  </div>
                  <div style={{ minWidth: 0, flex: 1 }}>
                    <div style={{ fontWeight: 700, fontSize: 15.5, letterSpacing: '-0.02em' }}>{p.name}</div>
                    <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{p.address}</div>
                  </div>
                  <Icon name="chevron-right" size={18} color="var(--text-muted)" />
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
                  <Tag>{p.role}</Tag>
                  <Tag>{p.phase}</Tag>
                  <span style={{ marginLeft: 'auto' }}>
                    {p.open > 0
                      ? <Badge tone="open" dot>{p.open} open</Badge>
                      : <Badge tone="answered" dot>Clear</Badge>}
                  </span>
                </div>
              </div>
            ))}
          </div>
        </div>
      );
    }

    // ===== Field log feed ==================================================
    const FILTERS = ['All', 'Open', 'In review', 'Synced'];
    function Feed({ project, rfis, onBack, onOpenRfi, onCapture, onSwitch }) {
      const [filter, setFilter] = useState('All');
      const pendingCount = rfis.filter((r) => !r.synced).length;
      const shown = rfis.filter((r) => {
        if (filter === 'All') return true;
        if (filter === 'Open') return r.tone === 'open';
        if (filter === 'In review') return r.tone === 'pending';
        if (filter === 'Synced') return r.synced;
        return true;
      });
      const accent = { open: 'var(--red-500)', pending: 'var(--yellow-500)', answered: 'var(--green-500)' };
      return (
        <div style={{ display: 'flex', flexDirection: 'column', height: '100%', position: 'relative' }}>
          <StatusBar />
          <Header
            title={project.name}
            sub={`${project.phase}`}
            onBack={onBack}
            right={<>
              <IconButton label="Switch project" variant="ghost" onClick={onSwitch}><Icon name="layout-grid" size={19} /></IconButton>
              <Avatar name="Sam Carter" size={32} />
            </>}
          />
          <div style={{ padding: '0 16px 10px', display: 'flex', flexDirection: 'column', gap: 11, flexShrink: 0 }}>
            <SyncStrip pending={pendingCount} when="2 min ago" />
            <div style={{ display: 'flex', gap: 7, overflowX: 'auto', paddingBottom: 2 }}>
              {FILTERS.map((f) => {
                const on = f === filter;
                return (
                  <button key={f} onClick={() => setFilter(f)}
                    style={{ flexShrink: 0, whiteSpace: 'nowrap', padding: '6px 13px', borderRadius: 'var(--radius-pill)', border: `1px solid ${on ? 'transparent' : 'var(--border-strong)'}`, background: on ? 'var(--n-900)' : 'var(--surface)', color: on ? 'var(--n-25)' : 'var(--text-secondary)', fontFamily: 'var(--font-sans)', fontWeight: 600, fontSize: 12.5, cursor: 'pointer', letterSpacing: '-0.01em' }}>
                    {f}
                  </button>
                );
              })}
            </div>
          </div>

          <div style={{ ...scrollBody, padding: '4px 16px 120px', display: 'flex', flexDirection: 'column', gap: 10 }}>
            {shown.length === 0 ? (
              <div style={{ textAlign: 'center', padding: '52px 20px', color: 'var(--text-muted)' }}>
                <Icon name="inbox" size={30} color="var(--text-muted)" style={{ margin: '0 auto 10px' }} />
                <div style={{ fontSize: 14, fontWeight: 600, color: 'var(--text-secondary)' }}>No RFIs here</div>
                <div className="obli-mono" style={{ fontSize: 11.5, marginTop: 4 }}>Tap the mic to capture one.</div>
              </div>
            ) : <div className="obli-label" style={{ paddingTop: 4 }}>Today</div>}
            {shown.map((it) => (
              <div key={it.id} onClick={() => onOpenRfi(it.id)} className="obli-card obli-card--interactive"
                style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderLeft: `3px solid ${accent[it.tone]}`, borderRadius: 'var(--radius-lg)', padding: 13, cursor: 'pointer', boxShadow: 'var(--shadow-xs)', display: 'flex', flexDirection: 'column', gap: 9 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  <Badge tone={it.tone} dot>{it.status}</Badge>
                  <span className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)', fontWeight: 600, whiteSpace: 'nowrap', flexShrink: 0 }}>{it.id}</span>
                  {!it.synced && <Icon name="refresh" size={13} color="var(--yellow-600)" title="Pending sync" />}
                  <span style={{ marginLeft: 'auto', fontSize: 11.5, color: 'var(--text-muted)', whiteSpace: 'nowrap', flexShrink: 0 }} className="obli-mono">{it.due}</span>
                </div>
                <div style={{ fontSize: 15, fontWeight: 600, letterSpacing: '-0.01em', lineHeight: 1.3 }}>{it.title}</div>
                <div style={{ display: 'flex', gap: 7, alignItems: 'center' }}>
                  <Tag icon={<Icon name="map-pin" size={12} />}>{it.loc}</Tag>
                  <Tag>Spec {it.spec}</Tag>
                  <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: 9 }}>
                    {it.photos > 0 && (
                      <span style={{ display: 'inline-flex', alignItems: 'center', gap: 3, color: 'var(--text-muted)', fontSize: 12 }} className="obli-mono">
                        <Icon name="camera" size={13} />{it.photos}
                      </span>
                    )}
                    <Avatar name={it.ball} size={22} />
                  </div>
                </div>
              </div>
            ))}
          </div>

          {/* Capture dock */}
          <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 7, padding: '14px 0 24px', background: 'linear-gradient(to top, var(--bg) 64%, transparent)', pointerEvents: 'none' }}>
            <div style={{ pointerEvents: 'auto', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 7 }}>
              <VoiceButton recording={false} size={64} onClick={onCapture} />
              <span className="obli-mono" style={{ fontSize: 10.5, letterSpacing: '0.12em', textTransform: 'uppercase', color: 'var(--text-muted)' }}>Hold to talk</span>
            </div>
          </div>
        </div>
      );
    }

    // ===== RFI detail ======================================================
    function RfiDetail({ rfi, onBack, onSend, onApprove }) {
      const [photos, setPhotos] = useState(rfi.photos || 0);
      const [busy, setBusy] = useState(false);
      const fileRef = useRef(null);
      const synced = rfi.synced;
      const answered = rfi.tone === 'answered';
      const toneToBadge = { open: 'open', pending: 'pending', answered: 'answered' };

      const addPhoto = () => setPhotos((n) => n + 1);

      const send = () => {
        setBusy(true);
        setTimeout(() => { setBusy(false); onSend(rfi.id); }, 900);
      };

      const photoHues = [210, 28, 150, 200, 40, 260];
      return (
        <div style={{ display: 'flex', flexDirection: 'column', height: '100%', position: 'relative' }}>
          <StatusBar />
          <Header
            title={rfi.id}
            sub={rfi.created}
            onBack={onBack}
            right={<IconButton label="More" variant="ghost"><Icon name="more-horizontal" size={20} /></IconButton>}
          />
          <div style={{ ...scrollBody, padding: '0 16px 150px', display: 'flex', flexDirection: 'column', gap: 16 }}>
            {/* status row */}
            <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
              <Badge tone={toneToBadge[rfi.tone]} dot>{rfi.status}</Badge>
              {!synced
                ? <Badge tone="pending">Not in Procore</Badge>
                : <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><Icon name="link" size={13} color="var(--blue-600)" /><span className="obli-mono" style={{ fontSize: 11.5, color: 'var(--blue-700)', fontWeight: 600 }}>Procore #{rfi.id.replace('RFI-', '')}</span></span>}
              {rfi.kind === 'request' && <Badge tone="neutral">Request</Badge>}
              <span style={{ marginLeft: 'auto', fontSize: 12, color: rfi.tone === 'open' ? 'var(--red-600)' : 'var(--text-muted)', fontWeight: 600 }} className="obli-mono">{rfi.due}</span>
            </div>

            <div style={{ fontSize: 21, fontWeight: 800, letterSpacing: '-0.025em', lineHeight: 1.2 }}>{rfi.title}</div>

            {rfi.question && (
              <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', padding: 13 }}>
                <span className="obli-label" style={{ fontSize: 9, color: 'var(--text-muted)' }}>Question</span>
                <p style={{ margin: '6px 0 0', fontSize: 13.5, lineHeight: 1.5, color: 'var(--text)' }}>{rfi.question}</p>
              </div>
            )}

            {/* meta grid */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px 12px', padding: '14px', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
              <Field label="Location" value={rfi.loc} mono />
              <Field label="Spec section" value={rfi.spec} mono />
              <Field label="Drawing" value={rfi.drawing} mono />
              <Field label="Ball in court" value={`${rfi.ball}${rfi.role ? ' · ' + rfi.role : ''}`} />
              {rfi.manager && <Field label="RFI manager" value={rfi.manager} />}
              {rfi.contractor && <Field label="Responsible" value={rfi.contractor} />}
              {rfi.costImpact && <Field label="Cost impact" value={rfi.costImpact} mono />}
              {rfi.scheduleImpact && <Field label="Schedule impact" value={rfi.scheduleImpact} mono />}
            </div>

            {/* transcript / voice note */}
            <div>
              <div className="obli-label" style={{ marginBottom: 8 }}>Voice note</div>
              <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', padding: 13, display: 'flex', flexDirection: 'column', gap: 11 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 11 }}>
                  <IconButton variant="solid" size="md" label="Play" style={{ borderRadius: '50%', width: 38, height: 38, background: 'var(--n-900)' }}><Icon name="play" size={16} color="var(--n-25)" /></IconButton>
                  <Waveform bars={26} color="var(--n-400)" height={26} barWidth={3} gap={3} seed={rfi.id.length + 4} style={{ flex: 1 }} />
                  <span className="obli-mono" style={{ fontSize: 12, color: 'var(--text-muted)' }}>{rfi.duration}</span>
                </div>
                <p style={{ margin: 0, fontSize: 13.5, lineHeight: 1.5, color: 'var(--text-secondary)' }}>
                  <span className="obli-label" style={{ display: 'inline-block', marginRight: 6, color: 'var(--text-muted)', fontSize: 9 }}>Transcript</span>
                  {rfi.transcript}
                </p>
              </div>
            </div>

            {/* photos */}
            <div>
              <div style={{ display: 'flex', alignItems: 'center', marginBottom: 8 }}>
                <span className="obli-label">Photos & attachments</span>
                <span className="obli-mono" style={{ marginLeft: 'auto', fontSize: 11, color: 'var(--text-muted)' }}>{photos} photo{photos === 1 ? '' : 's'}</span>
              </div>
              <input ref={fileRef} type="file" accept="image/*" capture="environment" style={{ display: 'none' }} onChange={addPhoto} />
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
                {Array.from({ length: photos }).map((_, i) => (
                  <PhotoTile key={i} label={`IMG_${4100 + i}`} h={86} hue={photoHues[i % photoHues.length]} />
                ))}
                <button onClick={() => fileRef.current && fileRef.current.click()}
                  style={{ height: 86, borderRadius: 'var(--radius-md)', border: '1.5px dashed var(--border-strong)', background: 'var(--surface-2)', cursor: 'pointer', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 4, color: 'var(--text-secondary)' }}>
                  <Icon name="camera" size={20} />
                  <span style={{ fontSize: 11, fontWeight: 600 }}>Add photo</span>
                </button>
              </div>
              <div style={{ display: 'flex', gap: 8, marginTop: 9 }}>
                <Button variant="secondary" size="sm" iconLeft={<Icon name="paperclip" size={15} />} onClick={() => fileRef.current && fileRef.current.click()}>Upload file</Button>
                <Button variant="secondary" size="sm" iconLeft={<Icon name="file-text" size={15} />}>Link drawing</Button>
              </div>
            </div>
          </div>

          {/* sticky action bar */}
          <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: '14px 16px 22px', background: 'var(--surface)', borderTop: '1px solid var(--border)', display: 'flex', gap: 10, boxShadow: '0 -8px 24px color-mix(in srgb, var(--n-950) 6%, transparent)' }}>
            <Button variant="secondary" size="lg" iconLeft={<Icon name="check" size={17} />} onClick={() => onApprove(rfi.id)} style={{ flex: 1, color: answered ? 'var(--green-700)' : 'var(--text)', borderColor: answered ? 'var(--green-500)' : 'var(--border-strong)' }}>
              {answered ? 'Approved' : 'Approve'}
            </Button>
            <Button variant={synced ? 'secondary' : 'primary'} size="lg" iconLeft={!busy && <Icon name={synced ? 'sync' : 'send'} size={17} />} onClick={send} disabled={busy} style={{ flex: 1.3 }}>
              {busy ? 'Sending…' : synced ? 'Resync' : 'Send to Procore'}
            </Button>
          </div>
        </div>
      );
    }

    // ===== Voice capture flow lives in capture.jsx (window.ObliCaptureFlow) =

    // ===== Account / settings =============================================
    function Settings({ onBack, onLogout }) {
      const [srcProcore, setSrcProcore] = useState(true);
      const [srcEmail, setSrcEmail] = useState(true);
      const brandChip = (letter, tint) => (
        <span style={{ width: 30, height: 30, borderRadius: 7, flexShrink: 0, background: tint, color: '#fff', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', fontFamily: 'var(--font-mono)', fontWeight: 700, fontSize: 15 }}>{letter}</span>
      );
      const acctRow = (chip, name, sub) => (
        <div style={{ display: 'flex', alignItems: 'center', gap: 11, padding: '11px 13px' }}>
          {chip}
          <div style={{ minWidth: 0, flex: 1 }}>
            <div style={{ fontWeight: 600, fontSize: 14 }}>{name}</div>
            <div className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{sub}</div>
          </div>
          <Badge tone="answered" dot>Connected</Badge>
        </div>
      );
      const srcRow = (icon, name, on, set, last) => (
        <div style={{ display: 'flex', alignItems: 'center', gap: 11, padding: '12px 13px', borderBottom: last ? 'none' : '1px solid var(--border)' }}>
          <Icon name={icon} size={18} color="var(--text-secondary)" />
          <span style={{ flex: 1, fontSize: 14, fontWeight: 500 }}>{name}</span>
          <Switch checked={on} onChange={set} />
        </div>
      );
      return (
        <div style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
          <StatusBar />
          <Header title="Account" onBack={onBack} />
          <div style={{ flex: 1, overflowY: 'auto', WebkitOverflowScrolling: 'touch', padding: '0 16px 28px', display: 'flex', flexDirection: 'column', gap: 18 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 13, padding: 14, background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
              <Avatar name="Sam Carter" size={48} />
              <div style={{ minWidth: 0 }}>
                <div style={{ fontWeight: 700, fontSize: 16, letterSpacing: '-0.02em' }}>Sam Carter</div>
                <div className="obli-mono" style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>Field Engineer</div>
                <div className="obli-mono" style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>sam.carter@obli.build</div>
              </div>
            </div>

            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              <span className="obli-label">Connected accounts</span>
              <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)', display: 'flex', flexDirection: 'column' }}>
                {acctRow(brandChip('G', '#4285F4'), 'Google', 'sam.carter@gmail.com')}
                <div style={{ height: 1, background: 'var(--border)', margin: '0 13px' }} />
                {acctRow(brandChip('P', 'var(--procore-orange)'), 'Procore', 'Obli · Sandbox Test Project')}
              </div>
            </div>

            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              <span className="obli-label">Obli can search to auto-fill RFIs</span>
              <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius-lg)' }}>
                {srcRow('link', 'Procore directory & RFIs', srcProcore, setSrcProcore)}
                {srcRow('inbox', 'Your email', srcEmail, setSrcEmail, true)}
              </div>
              <span style={{ fontSize: 11.5, color: 'var(--text-muted)', lineHeight: 1.45, padding: '0 2px' }}>Obli only reads these to fill fields on RFIs you're creating — like RFI manager, assignees, spec or cost code. Turn a source off to stop.</span>
            </div>

            <Button variant="secondary" size="lg" block onClick={onLogout} style={{ color: 'var(--red-600)', borderColor: 'var(--red-100)', marginTop: 2 }} iconLeft={<Icon name="arrow-up-right" size={16} color="var(--red-600)" style={{ transform: 'rotate(90deg)' }} />}>Log out</Button>
            <div className="obli-mono" style={{ fontSize: 10.5, color: 'var(--text-muted)', textAlign: 'center' }}>Obli 1.4.0</div>
          </div>
        </div>
      );
    }

    // ===== Root ============================================================
    function App() {
      const [authed, setAuthed] = useState(() => localStorage.getItem(AUTH_KEY) === '1');
      const [route, setRoute] = useState({ name: 'projects' }); // projects | feed | rfi
      const [projId, setProjId] = useState('mercer');
      const [data, setData] = useState(RFIS);
      const [capture, setCapture] = useState(false);
      const [toast, setToast] = useState(null);

      const project = PROJECTS.find((p) => p.id === projId);
      const rfis = data[projId] || [];

      useEffect(() => {
        if (!toast) return;
        const t = setTimeout(() => setToast(null), 2400);
        return () => clearTimeout(t);
      }, [toast]);

      const authIn = () => { localStorage.setItem(AUTH_KEY, '1'); setAuthed(true); };
      const logout = () => { localStorage.removeItem(AUTH_KEY); setAuthed(false); };

      const openProject = (id) => { setProjId(id); setRoute({ name: 'feed' }); };
      const openRfi = (id) => setRoute({ name: 'rfi', id });

      const mutate = (id, patch) => setData((d) => ({
        ...d,
        [projId]: d[projId].map((r) => (r.id === id ? { ...r, ...patch } : r)),
      }));

      const handleSend = (id) => {
        mutate(id, { synced: true });
        setToast({ icon: 'check-circle', text: `${id} sent to Procore` });
      };
      const handleApprove = (id) => {
        mutate(id, { tone: 'answered', status: 'Answered', synced: true, due: 'Answered' });
        setToast({ icon: 'check-circle', text: `${id} approved & logged in Procore` });
      };
      const handleCreate = (payload) => {
        const { vals, kind, photos, mode, durationTotal, transcript } = payload;
        const open = mode === 'open';
        const [ball, role] = (vals.assignee || '').split(' · ');
        const newRfi = {
          id: 'RFI-0429',
          tone: open ? 'open' : 'pending',
          status: open ? 'Open' : 'Draft',
          title: vals.subject,
          loc: vals.location,
          spec: (vals.spec || '').split(' — ')[0],
          drawing: vals.drawing,
          ball: (kind === 'request' ? (ball || 'Unassigned') : (ball || 'Unassigned')),
          role: role || (kind === 'request' ? 'Request' : ''),
          due: open ? 'Due in 3d' : 'Draft',
          created: 'Just now',
          synced: open,
          photos: photos || 0,
          duration: durationTotal || '0:37',
          transcript,
          question: vals.question,
          manager: vals.rfiManager,
          contractor: vals.contractor,
          costImpact: vals.costImpact,
          scheduleImpact: vals.scheduleImpact,
          costCode: vals.costCode,
          kind,
        };
        setData((d) => ({ ...d, [projId]: [newRfi, ...(d[projId] || [])] }));
        setCapture(false);
        setRoute({ name: 'rfi', id: newRfi.id });
        setToast(open
          ? { icon: 'check-circle', text: `RFI-0429 ${kind === 'request' ? 'logged to' : 'sent to'} Procore` }
          : { icon: 'file-text', text: 'Saved as draft RFI-0429', tone: 'amber' });
      };

      let screen;
      if (!authed) {
        screen = <Login onAuthed={authIn} />;
      } else if (route.name === 'projects') {
        screen = <Projects onOpen={openProject} onSettings={() => setRoute({ name: 'settings' })} />;
      } else if (route.name === 'settings') {
        screen = <Settings onBack={() => setRoute({ name: 'projects' })} onLogout={logout} />;
      } else if (route.name === 'feed') {
        screen = <Feed project={project} rfis={rfis} onBack={() => setRoute({ name: 'projects' })} onOpenRfi={openRfi} onCapture={() => setCapture(true)} onSwitch={() => setRoute({ name: 'projects' })} />;
      } else if (route.name === 'rfi') {
        const rfi = rfis.find((r) => r.id === route.id);
        screen = rfi ? <RfiDetail rfi={rfi} onBack={() => setRoute({ name: 'feed' })} onSend={handleSend} onApprove={handleApprove} /> : null;
      }

      return (
        <div className="frame">
          {screen}
          {capture && <CaptureFlow onClose={() => setCapture(false)} onCreate={handleCreate} />}
          {toast && <Toast icon={toast.icon} tone={toast.tone || 'synced'}>{toast.text}</Toast>}
        </div>
      );
    }

    ReactDOM.createRoot(document.getElementById('root')).render(<App />);
  }

  ready();
})();
