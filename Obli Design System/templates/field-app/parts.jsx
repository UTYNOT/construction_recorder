// templates/field-app/parts.jsx
// Shared data + presentational helpers for the Obli field app template.
// Reads core components from the compiled DS bundle namespace, exports
// helpers to window so app.jsx (a separate babel scope) can use them.
(function () {
  const NS = 'ObliDesignSystem_053ff0';

  // ----- Mock data ---------------------------------------------------------
  const PROJECTS = [
    {
      id: 'mercer',
      name: 'Mercer Tower',
      address: '410 Mercer St · Seattle, WA',
      role: 'Field Engineer',
      phase: 'Structure · L2',
      level: 'Level 2',
      open: 3,
      pending: 1,
      tone: 'open',
    },
    {
      id: 'harbor',
      name: 'Harborview MOB',
      address: '1100 9th Ave · Seattle, WA',
      role: 'Superintendent',
      phase: 'Envelope · L4',
      level: 'Level 4',
      open: 1,
      pending: 0,
      tone: 'pending',
    },
    {
      id: 'cedar',
      name: 'Cedar Logistics Hub',
      address: '8800 E Marginal · Tukwila, WA',
      role: 'Field Engineer',
      phase: 'Slab on grade',
      level: 'Grade',
      open: 0,
      pending: 0,
      tone: 'synced',
    },
  ];

  const RFIS = {
    mercer: [
      {
        id: 'RFI-0428', tone: 'open', status: 'Open',
        title: 'Rebar conflict at north stair landing',
        loc: 'Grid C4 / L2', spec: '03 30 00', drawing: 'S-204 · Rev 3',
        ball: 'Dana Reyes', role: 'SEOR', due: 'Due in 2d', created: 'Today · 8:42',
        synced: false, photos: 2, duration: '0:37',
        transcript: 'North stair landing — rebar conflict at grid C4. The #6 verticals from the shear wall are landing right where the embed plate sits. Need direction before we pour Thursday.',
      },
      {
        id: 'RFI-0427', tone: 'pending', status: 'In review',
        title: 'Door 2-114 swing clashes with electrical panel',
        loc: 'Grid B2 / L2', spec: '08 11 00', drawing: 'A-512 · Rev 2',
        ball: 'M. Okafor', role: 'Architect', due: 'Due in 4d', created: 'Today · 7:15',
        synced: true, photos: 1, duration: '0:22',
        transcript: 'Door 2-114 swing is hitting the panel schedule at B2. Looks like a 6 inch overlap. Confirm leaf direction or relocate panel.',
      },
      {
        id: 'RFI-0425', tone: 'answered', status: 'Answered',
        title: 'Confirm slab edge elevation at canopy',
        loc: 'Grid A1 / L3', spec: '03 30 00', drawing: 'S-118 · Rev 1',
        ball: 'Dana Reyes', role: 'SEOR', due: 'Answered', created: 'Yesterday',
        synced: true, photos: 0, duration: '0:18',
        transcript: 'Need the finish slab edge elevation at the canopy line, grid A1. Drawing shows two values.',
      },
    ],
    harbor: [
      {
        id: 'RFI-0431', tone: 'open', status: 'Open',
        title: 'Curtain wall anchor spacing at L4 mullion',
        loc: 'Grid D6 / L4', spec: '08 44 00', drawing: 'A-640 · Rev 1',
        ball: 'J. Whitfield', role: 'Architect', due: 'Due in 1d', created: 'Today · 9:05',
        synced: false, photos: 3, duration: '0:41',
        transcript: 'Curtain wall anchor spacing at the L4 mullion does not match the embed layout. Spacing on site is 18 inches, drawing calls 24.',
      },
    ],
    cedar: [],
  };

  // ----- Helpers -----------------------------------------------------------

  // Striped jobsite-photo placeholder. Real photos are the user's own.
  function PhotoTile({ label = 'jobsite photo', h = 96, hue = 210, style = {}, onClick }) {
    const stripe = `repeating-linear-gradient(135deg, color-mix(in srgb, hsl(${hue} 28% 60%) 14%, var(--n-100)) 0 10px, color-mix(in srgb, hsl(${hue} 28% 60%) 7%, var(--n-50)) 10px 20px)`;
    return React.createElement('div', {
      onClick,
      style: {
        position: 'relative', height: h, borderRadius: 'var(--radius-md)',
        border: '1px solid var(--border)', background: stripe, overflow: 'hidden',
        cursor: onClick ? 'pointer' : 'default', flexShrink: 0, ...style,
      },
    }, React.createElement('span', {
      className: 'obli-mono',
      style: {
        position: 'absolute', left: 7, bottom: 6, fontSize: 9.5, letterSpacing: '0.04em',
        color: 'var(--text-muted)', background: 'color-mix(in srgb, var(--n-0) 78%, transparent)',
        padding: '1px 5px', borderRadius: 3, textTransform: 'uppercase',
      },
    }, label));
  }

  // Sync status strip — the brand's "works offline, syncs when in signal".
  function SyncStrip({ pending = 0, when = '2 min ago', style = {} }) {
    const O = window[NS];
    const synced = pending === 0;
    return React.createElement('div', {
      style: {
        display: 'flex', alignItems: 'center', gap: 8, padding: '8px 14px',
        background: synced ? 'var(--info-bg)' : 'var(--warning-bg)',
        borderRadius: 'var(--radius-md)',
        border: `1px solid ${synced ? 'color-mix(in srgb, var(--blue-500) 22%, transparent)' : 'color-mix(in srgb, var(--yellow-500) 30%, transparent)'}`,
        ...style,
      },
    }, [
      React.createElement(O.Icon, { key: 'i', name: synced ? 'sync' : 'refresh', size: 15, color: synced ? 'var(--blue-600)' : 'var(--yellow-600)' }),
      React.createElement('span', {
        key: 't',
        style: { fontSize: 12.5, fontWeight: 600, color: synced ? 'var(--blue-700)' : 'var(--yellow-600)' },
      }, synced ? 'All RFIs synced to Procore' : `${pending} pending sync`),
      React.createElement('span', {
        key: 'w', className: 'obli-mono',
        style: { marginLeft: 'auto', fontSize: 11, color: 'var(--text-muted)' },
      }, synced ? when : 'no signal'),
    ]);
  }

  // Label / value meta row used in the RFI detail.
  function Field({ label, value, mono = false, valueColor }) {
    return React.createElement('div', { style: { display: 'flex', flexDirection: 'column', gap: 3 } }, [
      React.createElement('span', { key: 'l', className: 'obli-label', style: { fontSize: 9.5, color: 'var(--text-muted)' } }, label),
      React.createElement('span', {
        key: 'v',
        className: mono ? 'obli-mono' : undefined,
        style: { fontSize: mono ? 12.5 : 13.5, fontWeight: 600, color: valueColor || 'var(--text)', letterSpacing: mono ? '-0.01em' : '-0.005em' },
      }, value),
    ]);
  }

  // Brand auth button (Google / Procore) — simple lettermark chip, no faux logo.
  function AuthButton({ brand, onClick }) {
    const cfg = {
      google: { letter: 'G', tint: '#4285F4', label: 'Continue with Google' },
      procore: { letter: 'P', tint: 'var(--procore-orange)', label: 'Continue with Procore' },
    }[brand];
    return React.createElement('button', {
      type: 'button', onClick, className: 'obli-btn obli-btn--secondary',
      style: {
        display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 10, width: '100%',
        height: 48, background: 'var(--surface)', color: 'var(--text)',
        border: '1px solid var(--border-strong)', borderRadius: 'var(--radius-md)',
        fontFamily: 'var(--font-sans)', fontWeight: 600, fontSize: 14, cursor: 'pointer',
        letterSpacing: '-0.01em',
        transition: 'background var(--dur-fast) var(--ease-out), transform var(--dur-fast) var(--ease-out)',
      },
    }, [
      React.createElement('span', {
        key: 'c',
        style: {
          width: 22, height: 22, borderRadius: 5, flexShrink: 0,
          background: cfg.tint, color: '#fff', display: 'inline-flex', alignItems: 'center',
          justifyContent: 'center', fontFamily: 'var(--font-mono)', fontWeight: 700, fontSize: 13,
        },
      }, cfg.letter),
      React.createElement('span', { key: 'l' }, cfg.label),
    ]);
  }

  // Minimal phone status bar so screens read as a real device.
  function StatusBar({ dark = false }) {
    const fg = dark ? 'var(--n-25)' : 'var(--text)';
    return React.createElement('div', {
      style: {
        display: 'flex', alignItems: 'center', justifyContent: 'space-between',
        padding: '10px 22px 2px', flexShrink: 0,
      },
    }, [
      React.createElement('span', { key: 't', className: 'obli-mono', style: { fontSize: 13, fontWeight: 700, color: fg, letterSpacing: '0' } }, '9:41'),
      React.createElement('div', { key: 'r', style: { display: 'flex', gap: 5, alignItems: 'center' } }, [
        React.createElement('span', { key: 'a', style: { fontSize: 11, color: fg, fontWeight: 700 } }, '●●●'),
        React.createElement('span', { key: 'b', style: { width: 22, height: 11, border: `1.5px solid ${fg}`, borderRadius: 3, opacity: 0.9, display: 'inline-block', position: 'relative' } }),
      ]),
    ]);
  }

  // Toast — confirmation pill that floats up briefly.
  function Toast({ icon = 'check-circle', children, tone = 'synced' }) {
    const O = window[NS];
    const tints = {
      synced: { bg: 'var(--n-900)', fg: 'var(--n-25)', ic: 'var(--green-300, #9FD8B4)' },
      amber: { bg: 'var(--n-900)', fg: 'var(--n-25)', ic: 'var(--amber-400)' },
    }[tone];
    return React.createElement('div', {
      style: {
        position: 'absolute', left: 16, right: 16, bottom: 22, zIndex: 50,
        display: 'flex', alignItems: 'center', gap: 10, padding: '12px 16px',
        background: tints.bg, color: tints.fg, borderRadius: 'var(--radius-md)',
        boxShadow: 'var(--shadow-lg)', animation: 'obli-toast-in 220ms var(--ease-out)',
      },
    }, [
      React.createElement(O.Icon, { key: 'i', name: icon, size: 18, color: tints.ic }),
      React.createElement('span', { key: 't', style: { fontSize: 13.5, fontWeight: 600 } }, children),
    ]);
  }

  window.ObliFieldParts = { PROJECTS, RFIS, PhotoTile, SyncStrip, Field, AuthButton, StatusBar, Toast, NS };
})();
