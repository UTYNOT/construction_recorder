// ui_kits/mobile/Login.jsx — Obli sign-in
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const { Button, Input, Icon } = O;

  function Login({ onSignIn }) {
    return (
      <div style={{ height: '100%', display: 'flex', flexDirection: 'column', background: 'var(--bg)', padding: '0 26px' }}>
        {/* brand */}
        <div style={{ marginTop: 96, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 18 }}>
          <span style={{ width: 72, height: 72, borderRadius: 20, background: 'var(--n-950)', display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: 'var(--shadow-lg)' }}>
            <img src="../../assets/obli-mark.png" alt="Obli" style={{ width: 46, height: 46 }} />
          </span>
          <div style={{ textAlign: 'center' }}>
            <div style={{ fontWeight: 800, fontSize: 34, letterSpacing: '-0.04em', lineHeight: 1 }}>obli</div>
            <div style={{ marginTop: 8, fontSize: 15, color: 'var(--text-secondary)', fontWeight: 500 }}>Talk to the jobsite.</div>
          </div>
        </div>

        {/* form */}
        <div style={{ marginTop: 44, display: 'flex', flexDirection: 'column', gap: 14 }}>
          <Input label="Username" placeholder="sam.carter" defaultValue="sam.carter" iconLeft={<Icon name="user" size={16} />} />
          <Input label="Password" type="password" placeholder="••••••••" defaultValue="password" />
          <div style={{ marginTop: 4 }}>
            <Button variant="primary" size="lg" block onClick={onSignIn}>Sign in</Button>
          </div>
        </div>

        {/* divider */}
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, margin: '24px 0 18px' }}>
          <div style={{ flex: 1, height: 1, background: 'var(--border)' }} />
          <span className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)', letterSpacing: '0.08em' }}>OR CONNECT WITH</span>
          <div style={{ flex: 1, height: 1, background: 'var(--border)' }} />
        </div>

        {/* connect buttons */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          <button onClick={onSignIn} style={{ height: 50, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 10, background: 'var(--surface)', border: '1px solid var(--border-strong)', borderRadius: 'var(--radius-md)', cursor: 'pointer', fontSize: 15, fontWeight: 600, color: 'var(--text)' }}>
            <span style={{ width: 20, height: 20, borderRadius: '50%', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: 800, fontSize: 14, fontFamily: 'var(--font-sans)', color: 'var(--blue-600)', border: '2px solid var(--blue-500)' }}>G</span>
            Connect to Google
          </button>
          <button onClick={onSignIn} style={{ height: 50, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 10, background: 'var(--procore-orange)', border: '1px solid transparent', borderRadius: 'var(--radius-md)', cursor: 'pointer', fontSize: 15, fontWeight: 700, color: '#fff' }}>
            <span style={{ width: 20, height: 20, borderRadius: 5, background: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <Icon name="building" size={13} color="var(--procore-orange)" />
            </span>
            Connect to Procore
          </button>
        </div>

        <div style={{ marginTop: 'auto', marginBottom: 30, textAlign: 'center' }}>
          <span className="obli-mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>Synced with Procore · Mercer Tower</span>
        </div>
      </div>
    );
  }

  window.ObliApp = window.ObliApp || {};
  window.ObliApp.Login = Login;
})();
