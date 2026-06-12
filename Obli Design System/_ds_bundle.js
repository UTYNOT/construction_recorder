/* @ds-bundle: {"format":3,"namespace":"ObliDesignSystem_053ff0","components":[{"name":"Avatar","sourcePath":"components/core/Avatar.jsx"},{"name":"Badge","sourcePath":"components/core/Badge.jsx"},{"name":"Button","sourcePath":"components/core/Button.jsx"},{"name":"Card","sourcePath":"components/core/Card.jsx"},{"name":"IconButton","sourcePath":"components/core/IconButton.jsx"},{"name":"Input","sourcePath":"components/core/Input.jsx"},{"name":"Switch","sourcePath":"components/core/Switch.jsx"},{"name":"Tag","sourcePath":"components/core/Tag.jsx"},{"name":"Icon","sourcePath":"components/icon/Icon.jsx"},{"name":"ICON_NAMES","sourcePath":"components/icon/Icon.jsx"},{"name":"VoiceButton","sourcePath":"components/voice/VoiceButton.jsx"},{"name":"Waveform","sourcePath":"components/voice/Waveform.jsx"}],"sourceHashes":{"components/core/Avatar.jsx":"3eabe20bca2c","components/core/Badge.jsx":"a6041c4f1573","components/core/Button.jsx":"95e237b4d2b6","components/core/Card.jsx":"0aadc7a09a7a","components/core/IconButton.jsx":"9d1384dab31e","components/core/Input.jsx":"190ceb0cf8c6","components/core/Switch.jsx":"a3a3e853cd15","components/core/Tag.jsx":"cafca46a6228","components/icon/Icon.jsx":"d0ab8c9ab590","components/voice/VoiceButton.jsx":"80d5ad56738d","components/voice/Waveform.jsx":"89e5040e952c","ui_kits/mobile/Login.jsx":"923da79bb64c","ui_kits/mobile/MobileApp.jsx":"5bee1b956e81","ui_kits/mobile/RecordTab.jsx":"95e4fd7565d1","ui_kits/mobile/Recording.jsx":"1af9af135601","ui_kits/mobile/RecordsTab.jsx":"0942441a24b1","ui_kits/mobile/ReviewRFI.jsx":"98cb553592ac","ui_kits/mobile/RfiStatus.jsx":"bad08f5b5ec7","ui_kits/mobile/data.jsx":"e9357f8711c5","ui_kits/mobile/ios-frame.jsx":"be3343be4b51","ui_kits/mobile/ui.jsx":"25ba67b4d686","ui_kits/web/DetailPanel.jsx":"9a83e37dffcf","ui_kits/web/RfiTable.jsx":"ac64acce4a55","ui_kits/web/Sidebar.jsx":"3935f5015469","ui_kits/web/WebApp.jsx":"9a6aa88fe462","ui_kits/web/data.jsx":"b6baeb51406d"},"inlinedExternals":[],"unexposedExports":[]} */

(() => {

const __ds_ns = (window.ObliDesignSystem_053ff0 = window.ObliDesignSystem_053ff0 || {});

const __ds_scope = {};

(__ds_ns.__errors = __ds_ns.__errors || []);

// components/core/Avatar.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Avatar — initials or image. Trade-team member identity.
 */
function Avatar({
  name = '',
  src = null,
  size = 36,
  style = {},
  ...rest
}) {
  const initials = name.split(' ').map(p => p[0]).filter(Boolean).slice(0, 2).join('').toUpperCase();
  // deterministic warm tint from name
  const palette = ['var(--amber-500)', 'var(--blue-500)', 'var(--green-500)', 'var(--red-500)', 'var(--n-700)'];
  const idx = name ? name.charCodeAt(0) % palette.length : 0;
  return /*#__PURE__*/React.createElement("div", _extends({
    style: {
      width: size,
      height: size,
      borderRadius: 'var(--radius-circle)',
      background: src ? 'var(--surface-2)' : palette[idx],
      color: 'var(--n-0)',
      display: 'inline-flex',
      alignItems: 'center',
      justifyContent: 'center',
      fontFamily: 'var(--font-sans)',
      fontWeight: 'var(--weight-bold)',
      fontSize: size * 0.4,
      letterSpacing: '-0.02em',
      overflow: 'hidden',
      flexShrink: 0,
      ...style
    }
  }, rest), src ? /*#__PURE__*/React.createElement("img", {
    src: src,
    alt: name,
    style: {
      width: '100%',
      height: '100%',
      objectFit: 'cover'
    }
  }) : initials);
}
Object.assign(__ds_scope, { Avatar });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Avatar.jsx", error: String((e && e.message) || e) }); }

// components/core/Badge.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Status badge / pill. Workflow states + neutral. Mono label, dot optional.
 */
function Badge({
  children,
  tone = 'neutral',
  dot = false,
  size = 'md',
  style = {},
  ...rest
}) {
  const tones = {
    neutral: {
      bg: 'var(--surface-2)',
      fg: 'var(--text-secondary)',
      dotc: 'var(--n-400)'
    },
    open: {
      bg: 'var(--danger-bg)',
      fg: 'var(--red-700)',
      dotc: 'var(--red-500)'
    },
    pending: {
      bg: 'var(--warning-bg)',
      fg: 'var(--yellow-600)',
      dotc: 'var(--yellow-500)'
    },
    answered: {
      bg: 'var(--success-bg)',
      fg: 'var(--green-700)',
      dotc: 'var(--green-500)'
    },
    synced: {
      bg: 'var(--info-bg)',
      fg: 'var(--blue-700)',
      dotc: 'var(--blue-500)'
    },
    amber: {
      bg: 'var(--amber-50)',
      fg: 'var(--amber-700)',
      dotc: 'var(--amber-500)'
    }
  };
  const t = tones[tone] || tones.neutral;
  const sz = size === 'sm' ? {
    pad: '2px 8px',
    fs: 'var(--text-2xs)'
  } : {
    pad: '3px 10px',
    fs: 'var(--text-xs)'
  };
  return /*#__PURE__*/React.createElement("span", _extends({
    style: {
      display: 'inline-flex',
      alignItems: 'center',
      gap: 6,
      padding: sz.pad,
      background: t.bg,
      color: t.fg,
      fontFamily: 'var(--font-mono)',
      fontSize: sz.fs,
      fontWeight: 'var(--weight-semibold)',
      letterSpacing: 'var(--tracking-wide)',
      textTransform: 'uppercase',
      borderRadius: 'var(--radius-pill)',
      lineHeight: 1.2,
      whiteSpace: 'nowrap',
      ...style
    }
  }, rest), dot && /*#__PURE__*/React.createElement("span", {
    style: {
      width: 6,
      height: 6,
      borderRadius: '50%',
      background: t.dotc,
      flexShrink: 0
    }
  }), children);
}
Object.assign(__ds_scope, { Badge });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Badge.jsx", error: String((e && e.message) || e) }); }

// components/core/Button.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Obli Button — sturdy, field-ready. Amber primary with near-black label.
 */
function Button({
  children,
  variant = 'primary',
  size = 'md',
  iconLeft = null,
  iconRight = null,
  block = false,
  disabled = false,
  type = 'button',
  style = {},
  ...rest
}) {
  const sizes = {
    sm: {
      height: 32,
      padding: '0 12px',
      font: 'var(--text-sm)',
      gap: 6
    },
    md: {
      height: 40,
      padding: '0 16px',
      font: 'var(--text-sm)',
      gap: 8
    },
    lg: {
      height: 48,
      padding: '0 22px',
      font: 'var(--text-md)',
      gap: 8
    }
  };
  const s = sizes[size] || sizes.md;
  const variants = {
    primary: {
      background: 'var(--primary)',
      color: 'var(--on-primary)',
      border: '1px solid transparent'
    },
    secondary: {
      background: 'var(--surface)',
      color: 'var(--text)',
      border: '1px solid var(--border-strong)'
    },
    ghost: {
      background: 'transparent',
      color: 'var(--text)',
      border: '1px solid transparent'
    },
    danger: {
      background: 'var(--danger)',
      color: '#fff',
      border: '1px solid transparent'
    },
    dark: {
      background: 'var(--n-900)',
      color: 'var(--n-25)',
      border: '1px solid transparent'
    }
  };
  const v = variants[variant] || variants.primary;
  return /*#__PURE__*/React.createElement("button", _extends({
    type: type,
    disabled: disabled,
    className: `obli-btn obli-btn--${variant}`,
    style: {
      display: block ? 'flex' : 'inline-flex',
      width: block ? '100%' : 'auto',
      alignItems: 'center',
      justifyContent: 'center',
      gap: s.gap,
      height: s.height,
      padding: s.padding,
      fontFamily: 'var(--font-sans)',
      fontWeight: 'var(--weight-semibold)',
      fontSize: s.font,
      letterSpacing: 'var(--tracking-tight)',
      lineHeight: 1,
      borderRadius: 'var(--radius-md)',
      cursor: disabled ? 'not-allowed' : 'pointer',
      opacity: disabled ? 0.45 : 1,
      transition: 'background var(--dur-fast) var(--ease-out), transform var(--dur-fast) var(--ease-out), box-shadow var(--dur-fast) var(--ease-out)',
      whiteSpace: 'nowrap',
      ...v,
      ...style
    }
  }, rest), iconLeft && /*#__PURE__*/React.createElement("span", {
    style: {
      display: 'flex',
      flexShrink: 0
    }
  }, iconLeft), children && /*#__PURE__*/React.createElement("span", null, children), iconRight && /*#__PURE__*/React.createElement("span", {
    style: {
      display: 'flex',
      flexShrink: 0
    }
  }, iconRight));
}
Object.assign(__ds_scope, { Button });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Button.jsx", error: String((e && e.message) || e) }); }

// components/core/Card.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Surface container. Optional interactive (hover lift) and accent bar.
 */
function Card({
  children,
  interactive = false,
  padding = 'md',
  accent = null,
  style = {},
  ...rest
}) {
  const pads = {
    none: 0,
    sm: 'var(--space-3)',
    md: 'var(--space-4)',
    lg: 'var(--space-6)'
  };
  return /*#__PURE__*/React.createElement("div", _extends({
    className: interactive ? 'obli-card obli-card--interactive' : 'obli-card',
    style: {
      background: 'var(--surface)',
      border: '1px solid var(--border)',
      borderRadius: 'var(--radius-lg)',
      padding: pads[padding] ?? pads.md,
      boxShadow: 'var(--shadow-sm)',
      borderLeft: accent ? `3px solid ${accent}` : undefined,
      transition: 'box-shadow var(--dur-base) var(--ease-out), transform var(--dur-base) var(--ease-out)',
      cursor: interactive ? 'pointer' : 'default',
      ...style
    }
  }, rest), children);
}
Object.assign(__ds_scope, { Card });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Card.jsx", error: String((e && e.message) || e) }); }

// components/core/IconButton.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Square icon-only button. For toolbars, list rows, composer actions.
 */
function IconButton({
  children,
  size = 'md',
  variant = 'ghost',
  disabled = false,
  label,
  style = {},
  ...rest
}) {
  const dims = {
    sm: 32,
    md: 40,
    lg: 48
  };
  const d = dims[size] || dims.md;
  const variants = {
    ghost: {
      background: 'transparent',
      color: 'var(--text-secondary)',
      border: '1px solid transparent'
    },
    outline: {
      background: 'var(--surface)',
      color: 'var(--text)',
      border: '1px solid var(--border-strong)'
    },
    solid: {
      background: 'var(--n-900)',
      color: 'var(--n-25)',
      border: '1px solid transparent'
    }
  };
  const v = variants[variant] || variants.ghost;
  return /*#__PURE__*/React.createElement("button", _extends({
    type: "button",
    "aria-label": label,
    disabled: disabled,
    className: "obli-iconbtn",
    style: {
      display: 'inline-flex',
      alignItems: 'center',
      justifyContent: 'center',
      width: d,
      height: d,
      borderRadius: 'var(--radius-md)',
      cursor: disabled ? 'not-allowed' : 'pointer',
      opacity: disabled ? 0.45 : 1,
      transition: 'background var(--dur-fast) var(--ease-out), transform var(--dur-fast) var(--ease-out)',
      ...v,
      ...style
    }
  }, rest), children);
}
Object.assign(__ds_scope, { IconButton });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/IconButton.jsx", error: String((e && e.message) || e) }); }

// components/core/Input.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Text input with optional label, leading icon, and field-ready sizing.
 */
function Input({
  label,
  hint,
  error,
  iconLeft = null,
  size = 'md',
  id,
  style = {},
  ...rest
}) {
  const heights = {
    sm: 36,
    md: 44,
    lg: 52
  };
  const h = heights[size] || heights.md;
  const inputId = id || (label ? `in-${label.replace(/\s+/g, '-').toLowerCase()}` : undefined);
  return /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      flexDirection: 'column',
      gap: 6,
      width: '100%'
    }
  }, label && /*#__PURE__*/React.createElement("label", {
    htmlFor: inputId,
    className: "obli-label",
    style: {
      color: 'var(--text-secondary)'
    }
  }, label), /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'relative',
      display: 'flex',
      alignItems: 'center'
    }
  }, iconLeft && /*#__PURE__*/React.createElement("span", {
    style: {
      position: 'absolute',
      left: 12,
      display: 'flex',
      color: 'var(--text-muted)',
      pointerEvents: 'none'
    }
  }, iconLeft), /*#__PURE__*/React.createElement("input", _extends({
    id: inputId,
    className: "obli-input",
    style: {
      width: '100%',
      height: h,
      padding: iconLeft ? '0 14px 0 38px' : '0 14px',
      fontFamily: 'var(--font-sans)',
      fontSize: 'var(--text-md)',
      color: 'var(--text)',
      background: 'var(--surface)',
      border: `1px solid ${error ? 'var(--danger)' : 'var(--border-strong)'}`,
      borderRadius: 'var(--radius-md)',
      transition: 'border-color var(--dur-fast) var(--ease-out), box-shadow var(--dur-fast) var(--ease-out)',
      ...style
    }
  }, rest))), (hint || error) && /*#__PURE__*/React.createElement("span", {
    style: {
      fontSize: 'var(--text-xs)',
      color: error ? 'var(--danger)' : 'var(--text-muted)'
    }
  }, error || hint));
}
Object.assign(__ds_scope, { Input });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Input.jsx", error: String((e && e.message) || e) }); }

// components/core/Switch.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Switch — binary toggle. Amber when on.
 */
function Switch({
  checked = false,
  onChange,
  disabled = false,
  label,
  style = {},
  ...rest
}) {
  const toggle = () => {
    if (!disabled && onChange) onChange(!checked);
  };
  const control = /*#__PURE__*/React.createElement("button", _extends({
    type: "button",
    role: "switch",
    "aria-checked": checked,
    disabled: disabled,
    onClick: toggle,
    style: {
      width: 42,
      height: 24,
      borderRadius: 'var(--radius-pill)',
      background: checked ? 'var(--primary)' : 'var(--n-300)',
      border: 'none',
      padding: 2,
      cursor: disabled ? 'not-allowed' : 'pointer',
      opacity: disabled ? 0.5 : 1,
      display: 'inline-flex',
      alignItems: 'center',
      transition: 'background var(--dur-base) var(--ease-out)',
      flexShrink: 0,
      ...style
    }
  }, rest), /*#__PURE__*/React.createElement("span", {
    style: {
      width: 20,
      height: 20,
      borderRadius: '50%',
      background: 'var(--n-0)',
      boxShadow: 'var(--shadow-sm)',
      transform: checked ? 'translateX(18px)' : 'translateX(0)',
      transition: 'transform var(--dur-base) var(--ease-out)'
    }
  }));
  if (!label) return control;
  return /*#__PURE__*/React.createElement("label", {
    style: {
      display: 'inline-flex',
      alignItems: 'center',
      gap: 10,
      cursor: disabled ? 'not-allowed' : 'pointer'
    }
  }, control, /*#__PURE__*/React.createElement("span", {
    style: {
      fontSize: 'var(--text-sm)',
      color: 'var(--text)'
    }
  }, label));
}
Object.assign(__ds_scope, { Switch });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Switch.jsx", error: String((e && e.message) || e) }); }

// components/core/Tag.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Tag — mono metadata chip. Spec refs, grid locations, trades.
 */
function Tag({
  children,
  icon = null,
  onRemove = null,
  style = {},
  ...rest
}) {
  return /*#__PURE__*/React.createElement("span", _extends({
    style: {
      display: 'inline-flex',
      alignItems: 'center',
      gap: 5,
      padding: '3px 8px',
      background: 'var(--surface-2)',
      border: '1px solid var(--border)',
      borderRadius: 'var(--radius-sm)',
      fontFamily: 'var(--font-mono)',
      fontSize: 'var(--text-xs)',
      fontWeight: 'var(--weight-medium)',
      color: 'var(--text-secondary)',
      letterSpacing: 'var(--tracking-tight)',
      whiteSpace: 'nowrap',
      ...style
    }
  }, rest), icon && /*#__PURE__*/React.createElement("span", {
    style: {
      display: 'flex',
      color: 'var(--text-muted)'
    }
  }, icon), children, onRemove && /*#__PURE__*/React.createElement("button", {
    type: "button",
    onClick: onRemove,
    "aria-label": "Remove",
    style: {
      border: 'none',
      background: 'transparent',
      cursor: 'pointer',
      color: 'var(--text-muted)',
      padding: 0,
      marginLeft: 2,
      display: 'flex',
      lineHeight: 0
    }
  }, /*#__PURE__*/React.createElement("svg", {
    width: "12",
    height: "12",
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    strokeWidth: "2.5",
    strokeLinecap: "round"
  }, /*#__PURE__*/React.createElement("path", {
    d: "M18 6 6 18M6 6l12 12"
  }))));
}
Object.assign(__ds_scope, { Tag });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/core/Tag.jsx", error: String((e && e.message) || e) }); }

// components/icon/Icon.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Obli icon set — Lucide-style line icons, 2px stroke, 24px grid.
 * Curated subset relevant to field capture + RFI workflows.
 */
const PATHS = {
  mic: '<rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M12 18v3"/>',
  'mic-off': '<path d="M16 9.5V5a4 4 0 0 0-7.6-1.7"/><path d="M9 9v2a3 3 0 0 0 5.1 2.1"/><path d="M5 11a7 7 0 0 0 10.7 6"/><path d="M12 18v3"/><path d="m2 2 20 20"/>',
  play: '<polygon points="6 3 20 12 6 21 6 3"/>',
  pause: '<rect x="6" y="4" width="4" height="16" rx="1"/><rect x="14" y="4" width="4" height="16" rx="1"/>',
  'file-text': '<path d="M15 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7Z"/><path d="M14 2v5h5"/><path d="M9 13h6"/><path d="M9 17h4"/>',
  check: '<path d="M20 6 9 17l-5-5"/>',
  'check-circle': '<circle cx="12" cy="12" r="9"/><path d="m9 12 2 2 4-4"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  search: '<circle cx="11" cy="11" r="7"/><path d="m21 21-4.3-4.3"/>',
  'chevron-right': '<path d="m9 18 6-6-6-6"/>',
  'chevron-down': '<path d="m6 9 6 6 6-6"/>',
  'arrow-right': '<path d="M5 12h14M13 5l7 7-7 7"/>',
  'arrow-up-right': '<path d="M7 17 17 7M7 7h10v10"/>',
  refresh: '<path d="M3 12a9 9 0 0 1 15-6.7L21 8"/><path d="M21 3v5h-5"/><path d="M21 12a9 9 0 0 1-15 6.7L3 16"/><path d="M3 21v-5h5"/>',
  sync: '<path d="M21 2v6h-6"/><path d="M3 12a9 9 0 0 1 15-6.7L21 8"/><path d="M3 22v-6h6"/><path d="M21 12a9 9 0 0 1-15 6.7L3 16"/>',
  'map-pin': '<path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="3"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  'hard-hat': '<path d="M2 18a1 1 0 0 0 1 1h18a1 1 0 0 0 1-1v-2a8 8 0 0 0-16 0Z"/><path d="M10 10V5a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1v5"/><path d="M4 15v-2"/><path d="M20 15v-2"/>',
  bell: '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.9 1.9 0 0 0 3.4 0"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
  send: '<path d="M22 2 11 13"/><path d="M22 2 15 22l-4-9-9-4Z"/>',
  camera: '<path d="M14.5 4h-5L7 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2h-3Z"/><circle cx="12" cy="13" r="3.5"/>',
  paperclip: '<path d="m21 8-9.5 9.5a4 4 0 0 1-6-6L14 3.5a2.5 2.5 0 0 1 4 3.5l-8.5 8.5a1 1 0 0 1-1.5-1.5L15 7"/>',
  'more-horizontal': '<circle cx="5" cy="12" r="1.5"/><circle cx="12" cy="12" r="1.5"/><circle cx="19" cy="12" r="1.5"/>',
  'layout-grid': '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
  inbox: '<path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.8 4H7.2a2 2 0 0 0-1.7 1.1Z"/>',
  filter: '<path d="M22 3H2l8 9.5V19l4 2v-8.5L22 3Z"/>',
  x: '<path d="M18 6 6 18M6 6l12 12"/>',
  settings: '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.6 1.6 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.6 1.6 0 0 0-2.7 1.1V21a2 2 0 1 1-4 0v-.1A1.6 1.6 0 0 0 7 19.4a1.6 1.6 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.6 1.6 0 0 0-1.1-2.7H1a2 2 0 1 1 0-4h.1A1.6 1.6 0 0 0 2.6 7a1.6 1.6 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.6 1.6 0 0 0 1.8.3H7a1.6 1.6 0 0 0 1-1.5V1a2 2 0 1 1 4 0v.1a1.6 1.6 0 0 0 2.7 1.1l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.6 1.6 0 0 0-.3 1.8V7a1.6 1.6 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.6 1.6 0 0 0-1.5 1Z"/>',
  link: '<path d="M10 13a5 5 0 0 0 7 0l3-3a5 5 0 0 0-7-7l-1.5 1.5"/><path d="M14 11a5 5 0 0 0-7 0l-3 3a5 5 0 0 0 7 7l1.5-1.5"/>',
  'alert-triangle': '<path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"/><path d="M12 9v4"/><path d="M12 17h.01"/>',
  building: '<rect x="4" y="2" width="16" height="20" rx="1"/><path d="M9 22v-4h6v4"/><path d="M8 6h.01M12 6h.01M16 6h.01M8 10h.01M12 10h.01M16 10h.01M8 14h.01M12 14h.01M16 14h.01"/>'
};
function Icon({
  name,
  size = 20,
  strokeWidth = 2,
  color = 'currentColor',
  style = {},
  ...rest
}) {
  const d = PATHS[name];
  return /*#__PURE__*/React.createElement("svg", _extends({
    width: size,
    height: size,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: color,
    strokeWidth: strokeWidth,
    strokeLinecap: "round",
    strokeLinejoin: "round",
    style: {
      display: 'block',
      flexShrink: 0,
      ...style
    },
    "aria-hidden": "true",
    dangerouslySetInnerHTML: {
      __html: d || ''
    }
  }, rest));
}

/** Names available in the Obli icon set. */
const ICON_NAMES = Object.keys(PATHS);
Object.assign(__ds_scope, { Icon, ICON_NAMES });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/icon/Icon.jsx", error: String((e && e.message) || e) }); }

// components/voice/VoiceButton.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * VoiceButton — Obli's signature capture control. Green "ready" mic that
 * becomes a red pulsing stop while recording. The product's primary affordance.
 */
function VoiceButton({
  recording = false,
  size = 72,
  onClick,
  label,
  style = {},
  ...rest
}) {
  return /*#__PURE__*/React.createElement("button", _extends({
    type: "button",
    onClick: onClick,
    "aria-label": label || (recording ? 'Stop recording' : 'Start voice note'),
    "aria-pressed": recording,
    className: "obli-voicebtn",
    style: {
      width: size,
      height: size,
      borderRadius: '50%',
      border: 'none',
      cursor: 'pointer',
      display: 'inline-flex',
      alignItems: 'center',
      justifyContent: 'center',
      background: recording ? 'var(--red-500)' : 'var(--green-500)',
      color: '#fff',
      boxShadow: recording ? '0 0 0 0 color-mix(in srgb, var(--red-500) 50%, transparent)' : '0 6px 20px color-mix(in srgb, var(--green-500) 42%, transparent)',
      animation: recording ? 'obli-pulse 1.4s var(--ease-out) infinite' : 'none',
      transition: 'background var(--dur-base) var(--ease-out), transform var(--dur-fast) var(--ease-out)',
      ...style
    }
  }, rest), recording ? /*#__PURE__*/React.createElement("span", {
    style: {
      width: size * 0.3,
      height: size * 0.3,
      borderRadius: 4,
      background: '#fff'
    }
  }) : /*#__PURE__*/React.createElement("svg", {
    width: size * 0.42,
    height: size * 0.42,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    strokeWidth: "2",
    strokeLinecap: "round",
    strokeLinejoin: "round"
  }, /*#__PURE__*/React.createElement("rect", {
    x: "9",
    y: "2",
    width: "6",
    height: "12",
    rx: "3",
    fill: "currentColor",
    stroke: "none"
  }), /*#__PURE__*/React.createElement("path", {
    d: "M5 11a7 7 0 0 0 14 0"
  }), /*#__PURE__*/React.createElement("path", {
    d: "M12 18v3"
  })));
}
Object.assign(__ds_scope, { VoiceButton });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/voice/VoiceButton.jsx", error: String((e && e.message) || e) }); }

// components/voice/Waveform.jsx
try { (() => {
function _extends() { return _extends = Object.assign ? Object.assign.bind() : function (n) { for (var e = 1; e < arguments.length; e++) { var t = arguments[e]; for (var r in t) ({}).hasOwnProperty.call(t, r) && (n[r] = t[r]); } return n; }, _extends.apply(null, arguments); }
/**
 * Waveform — audio capture visualization. Animated bars while live,
 * static seeded bars for a recorded clip.
 */
function Waveform({
  bars = 28,
  live = false,
  color = 'var(--amber-500)',
  height = 40,
  barWidth = 4,
  gap = 4,
  seed = 7,
  style = {},
  ...rest
}) {
  // deterministic pseudo-random heights so a clip looks stable
  const heights = Array.from({
    length: bars
  }, (_, i) => {
    const n = Math.sin((i + 1) * seed * 0.7) * 0.5 + 0.5;
    return 0.25 + n * 0.75;
  });
  return /*#__PURE__*/React.createElement("div", _extends({
    style: {
      display: 'flex',
      alignItems: 'center',
      gap,
      height,
      ...style
    }
  }, rest), heights.map((h, i) => /*#__PURE__*/React.createElement("span", {
    key: i,
    style: {
      display: 'block',
      width: barWidth,
      height: `${Math.round(h * height)}px`,
      borderRadius: 'var(--radius-pill)',
      background: color,
      transformOrigin: 'center',
      animation: live ? `obli-wave ${0.7 + i % 5 * 0.12}s var(--ease-standard) ${i * 0.04}s infinite` : 'none'
    }
  })));
}
Object.assign(__ds_scope, { Waveform });
})(); } catch (e) { __ds_ns.__errors.push({ path: "components/voice/Waveform.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/Login.jsx
try { (() => {
// ui_kits/mobile/Login.jsx — Obli sign-in
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Button,
    Input,
    Icon
  } = O;
  function Login({
    onSignIn
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--bg)',
        padding: '0 26px'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 96,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        gap: 18
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 72,
        height: 72,
        borderRadius: 20,
        background: 'var(--n-950)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        boxShadow: 'var(--shadow-lg)'
      }
    }, /*#__PURE__*/React.createElement("img", {
      src: "../../assets/obli-mark.png",
      alt: "Obli",
      style: {
        width: 46,
        height: 46
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        textAlign: 'center'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontWeight: 800,
        fontSize: 34,
        letterSpacing: '-0.04em',
        lineHeight: 1
      }
    }, "obli"), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 8,
        fontSize: 15,
        color: 'var(--text-secondary)',
        fontWeight: 500
      }
    }, "Talk to the jobsite."))), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 44,
        display: 'flex',
        flexDirection: 'column',
        gap: 14
      }
    }, /*#__PURE__*/React.createElement(Input, {
      label: "Username",
      placeholder: "sam.carter",
      defaultValue: "sam.carter",
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "user",
        size: 16
      })
    }), /*#__PURE__*/React.createElement(Input, {
      label: "Password",
      type: "password",
      placeholder: "\u2022\u2022\u2022\u2022\u2022\u2022\u2022\u2022",
      defaultValue: "password"
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 4
      }
    }, /*#__PURE__*/React.createElement(Button, {
      variant: "primary",
      size: "lg",
      block: true,
      onClick: onSignIn
    }, "Sign in"))), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        margin: '24px 0 18px'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        height: 1,
        background: 'var(--border)'
      }
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)',
        letterSpacing: '0.08em'
      }
    }, "OR CONNECT WITH"), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        height: 1,
        background: 'var(--border)'
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        flexDirection: 'column',
        gap: 10
      }
    }, /*#__PURE__*/React.createElement("button", {
      onClick: onSignIn,
      style: {
        height: 50,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 10,
        background: 'var(--surface)',
        border: '1px solid var(--border-strong)',
        borderRadius: 'var(--radius-md)',
        cursor: 'pointer',
        fontSize: 15,
        fontWeight: 600,
        color: 'var(--text)'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 20,
        height: 20,
        borderRadius: '50%',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        fontWeight: 800,
        fontSize: 14,
        fontFamily: 'var(--font-sans)',
        color: 'var(--blue-600)',
        border: '2px solid var(--blue-500)'
      }
    }, "G"), "Connect to Google"), /*#__PURE__*/React.createElement("button", {
      onClick: onSignIn,
      style: {
        height: 50,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 10,
        background: 'var(--procore-orange)',
        border: '1px solid transparent',
        borderRadius: 'var(--radius-md)',
        cursor: 'pointer',
        fontSize: 15,
        fontWeight: 700,
        color: '#fff'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 20,
        height: 20,
        borderRadius: 5,
        background: '#fff',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "building",
      size: 13,
      color: "var(--procore-orange)"
    })), "Connect to Procore")), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 'auto',
        marginBottom: 30,
        textAlign: 'center'
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, "Synced with Procore \xB7 Mercer Tower")));
  }
  window.ObliApp = window.ObliApp || {};
  window.ObliApp.Login = Login;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/Login.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/MobileApp.jsx
try { (() => {
// ui_kits/mobile/MobileApp.jsx — Obli field app shell + flow
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Login,
    RecordTab,
    Recording,
    RecordsTab,
    ReviewRFI,
    RfiStatus,
    TabBar,
    RECORDINGS,
    PROJECT
  } = window.ObliApp;
  const NEW_REC = {
    id: 'rec-new',
    title: 'Rebar conflict at north stair landing — Grid C4',
    dur: '0:37',
    time: 'Just now',
    status: 'new',
    loc: 'Grid C4 · L2'
  };
  function MobileApp() {
    const [loggedIn, setLoggedIn] = React.useState(false);
    const [tab, setTab] = React.useState('record');
    const [view, setView] = React.useState('record'); // record | records | recording | review | status
    const [records, setRecords] = React.useState(RECORDINGS);
    const [newRec, setNewRec] = React.useState(null);
    const [active, setActive] = React.useState(null);
    const [justSubmitted, setJustSubmitted] = React.useState(false);
    const [dur, setDur] = React.useState('0:37');
    const goTab = t => {
      setTab(t);
      setView(t);
    };
    const onStop = d => {
      const rec = {
        ...NEW_REC,
        dur: d || '0:37'
      };
      setDur(rec.dur);
      setNewRec(rec);
      setRecords(cur => [rec, ...cur.filter(r => r.id !== rec.id)]);
      setView('record');
      setTab('record');
    };
    const openRecord = rec => {
      setActive(rec);
      if (rec.status === 'new') {
        setDur(rec.dur);
        setView('review');
      } else {
        setJustSubmitted(false);
        setView('status');
      }
    };
    const submit = () => {
      const submittedRec = {
        ...(newRec || NEW_REC),
        status: 'pending',
        rfi: 'RFI-0429',
        ballInCourt: 'Elena Voss',
        time: 'Just now'
      };
      setRecords(cur => cur.map(r => r.id === submittedRec.id ? submittedRec : r));
      setActive(submittedRec);
      setNewRec(null);
      setJustSubmitted(true);
      setView('status');
    };
    if (!loggedIn) {
      return /*#__PURE__*/React.createElement(window.IOSDevice, null, /*#__PURE__*/React.createElement(Login, {
        onSignIn: () => {
          setLoggedIn(true);
          setView('record');
          setTab('record');
        }
      }));
    }
    const showTabs = view === 'record' || view === 'records';
    return /*#__PURE__*/React.createElement(window.IOSDevice, null, /*#__PURE__*/React.createElement("div", {
      style: {
        position: 'relative',
        height: '100%',
        display: 'flex',
        flexDirection: 'column'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        minHeight: 0,
        position: 'relative'
      }
    }, view === 'record' && /*#__PURE__*/React.createElement(RecordTab, {
      project: PROJECT,
      onStart: () => setView('recording'),
      lastSaved: newRec,
      onReview: () => {
        setActive(newRec);
        setDur(newRec.dur);
        setView('review');
      }
    }), view === 'records' && /*#__PURE__*/React.createElement(RecordsTab, {
      records: records,
      onOpen: openRecord
    }), view === 'recording' && /*#__PURE__*/React.createElement(Recording, {
      onStop: onStop,
      onCancel: () => {
        setView('record');
        setTab('record');
      }
    }), view === 'review' && /*#__PURE__*/React.createElement(ReviewRFI, {
      dur: dur,
      onBack: () => {
        setView('records');
        setTab('records');
      },
      onSubmit: submit
    }), view === 'status' && /*#__PURE__*/React.createElement(RfiStatus, {
      rec: active,
      justSubmitted: justSubmitted,
      onBack: () => {
        setView('records');
        setTab('records');
        setJustSubmitted(false);
      }
    })), showTabs && /*#__PURE__*/React.createElement(TabBar, {
      tab: tab,
      onTab: goTab
    })));
  }
  window.ObliApp.App = MobileApp;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/MobileApp.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/RecordTab.jsx
try { (() => {
// ui_kits/mobile/RecordTab.jsx — home / record screen
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Icon,
    VoiceButton,
    Avatar,
    Badge
  } = O;
  const {
    AppHeader
  } = window.ObliApp;
  function RecordTab({
    project,
    onStart,
    lastSaved,
    onReview
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--bg)'
      }
    }, /*#__PURE__*/React.createElement(AppHeader, {
      title: "Obli",
      subtitle: `${project.code} · ${project.name}`,
      right: /*#__PURE__*/React.createElement(Avatar, {
        name: "Sam Carter",
        size: 34
      })
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        padding: '0 28px',
        gap: 0
      }
    }, lastSaved && /*#__PURE__*/React.createElement("button", {
      onClick: onReview,
      style: {
        marginBottom: 36,
        width: '100%',
        textAlign: 'left',
        cursor: 'pointer',
        background: 'var(--surface)',
        border: '1px solid var(--amber-300)',
        borderRadius: 'var(--radius-lg)',
        padding: 14,
        boxShadow: '0 0 0 3px var(--amber-50)',
        display: 'flex',
        alignItems: 'center',
        gap: 12
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 38,
        height: 38,
        borderRadius: 10,
        background: 'var(--amber-50)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "file-text",
      size: 18,
      color: "var(--amber-600)"
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        minWidth: 0,
        flex: 1
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 14,
        fontWeight: 700
      }
    }, "Voice note ready to sync"), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, lastSaved.dur, " \xB7 tap to review the RFI")), /*#__PURE__*/React.createElement(Icon, {
      name: "chevron-right",
      size: 20,
      color: "var(--text-muted)"
    })), /*#__PURE__*/React.createElement(VoiceButton, {
      recording: false,
      size: 132,
      onClick: onStart
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 26,
        textAlign: 'center'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 19,
        fontWeight: 700,
        letterSpacing: '-0.02em'
      }
    }, "Tap to capture"), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 6,
        fontSize: 14,
        color: 'var(--text-secondary)',
        maxWidth: 240,
        lineHeight: 1.45
      }
    }, "Speak what you see. Obli turns it into the right Procore record."))), /*#__PURE__*/React.createElement("div", {
      style: {
        margin: '0 18px 18px',
        padding: '11px 14px',
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        background: 'var(--surface-2)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-md)'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "mic",
      size: 16,
      color: "var(--text-muted)"
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 12.5,
        color: 'var(--text-secondary)'
      }
    }, "\"North stair, rebar conflict at grid C4\u2026\""), /*#__PURE__*/React.createElement(Badge, {
      tone: "amber",
      style: {
        marginLeft: 'auto'
      }
    }, "RFI")));
  }
  window.ObliApp = window.ObliApp || {};
  window.ObliApp.RecordTab = RecordTab;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/RecordTab.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/Recording.jsx
try { (() => {
// ui_kits/mobile/Recording.jsx — active capture (light)
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Icon,
    Waveform,
    VoiceButton
  } = O;
  const {
    TRANSCRIPT
  } = window.ObliApp;
  function Recording({
    onStop,
    onCancel
  }) {
    const [secs, setSecs] = React.useState(0);
    const [shown, setShown] = React.useState('');
    React.useEffect(() => {
      const t = setInterval(() => setSecs(s => s + 1), 1000);
      return () => clearInterval(t);
    }, []);
    React.useEffect(() => {
      let i = 0;
      const t = setInterval(() => {
        i += 2;
        setShown(TRANSCRIPT.slice(0, i));
        if (i >= TRANSCRIPT.length) clearInterval(t);
      }, 45);
      return () => clearInterval(t);
    }, []);
    const mm = String(Math.floor(secs / 60)).padStart(2, '0');
    const ss = String(secs % 60).padStart(2, '0');
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--bg)',
        color: 'var(--text)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '52px 20px 0',
        display: 'flex',
        alignItems: 'center'
      }
    }, /*#__PURE__*/React.createElement("button", {
      onClick: onCancel,
      style: {
        background: 'transparent',
        border: 'none',
        color: 'var(--text-secondary)',
        cursor: 'pointer',
        display: 'flex',
        alignItems: 'center',
        gap: 6,
        fontSize: 14,
        padding: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "x",
      size: 18
    }), " Cancel"), /*#__PURE__*/React.createElement("div", {
      style: {
        marginLeft: 'auto',
        display: 'flex',
        alignItems: 'center',
        gap: 8
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 9,
        height: 9,
        borderRadius: '50%',
        background: 'var(--red-500)',
        animation: 'obli-pulse 1.4s var(--ease-out) infinite'
      }
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 13,
        color: 'var(--red-600)',
        letterSpacing: '0.04em',
        fontWeight: 600
      }
    }, "REC"))), /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '30px 20px 0',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        gap: 24
      }
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 54,
        fontWeight: 600,
        letterSpacing: '-0.02em',
        fontVariantNumeric: 'tabular-nums'
      }
    }, mm, ":", ss), /*#__PURE__*/React.createElement(Waveform, {
      live: true,
      bars: 32,
      color: "var(--amber-500)",
      height: 66,
      barWidth: 4,
      gap: 4
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        overflow: 'auto',
        padding: '30px 22px 16px'
      }
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 10,
        display: 'flex',
        alignItems: 'center',
        gap: 6
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "file-text",
      size: 13,
      color: "var(--text-muted)"
    }), " Live transcript"), /*#__PURE__*/React.createElement("p", {
      style: {
        fontSize: 18,
        lineHeight: 1.5,
        color: 'var(--text)'
      }
    }, shown, /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'inline-block',
        width: 2,
        height: 20,
        background: 'var(--amber-500)',
        marginLeft: 2,
        verticalAlign: 'middle',
        animation: 'obli-wave 1s steps(1) infinite'
      }
    }))), /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '0 20px 40px',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        gap: 16
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        gap: 8
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 6,
        padding: '4px 10px',
        borderRadius: 999,
        background: 'var(--surface-2)',
        border: '1px solid var(--border)',
        fontSize: 11,
        color: 'var(--text-secondary)',
        fontFamily: 'var(--font-mono)'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "map-pin",
      size: 12,
      color: "var(--amber-600)"
    }), " Grid C4 \xB7 auto"), /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 6,
        padding: '4px 10px',
        borderRadius: 999,
        background: 'var(--surface-2)',
        border: '1px solid var(--border)',
        fontSize: 11,
        color: 'var(--text-secondary)',
        fontFamily: 'var(--font-mono)'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "hard-hat",
      size: 12,
      color: "var(--amber-600)"
    }), " RFI detected")), /*#__PURE__*/React.createElement(VoiceButton, {
      recording: true,
      size: 78,
      onClick: () => onStop(`0:${String(Math.max(secs, 5)).padStart(2, '0')}`)
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        letterSpacing: '0.1em',
        textTransform: 'uppercase',
        color: 'var(--text-muted)'
      }
    }, "Tap to stop")));
  }
  window.ObliApp = window.ObliApp || {};
  window.ObliApp.Recording = Recording;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/Recording.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/RecordsTab.jsx
try { (() => {
// ui_kits/mobile/RecordsTab.jsx — past recordings + RFI status
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Icon,
    Badge,
    Waveform
  } = O;
  const {
    AppHeader,
    STATUS_META
  } = window.ObliApp;
  function Row({
    rec,
    onOpen
  }) {
    const meta = STATUS_META[rec.status] || STATUS_META.new;
    const needsSync = rec.status === 'new';
    return /*#__PURE__*/React.createElement("button", {
      onClick: () => onOpen(rec),
      style: {
        textAlign: 'left',
        width: '100%',
        cursor: 'pointer',
        background: 'var(--surface)',
        border: `1px solid ${needsSync ? 'var(--amber-300)' : 'var(--border)'}`,
        borderRadius: 'var(--radius-lg)',
        padding: 14,
        display: 'flex',
        flexDirection: 'column',
        gap: 10,
        boxShadow: needsSync ? '0 0 0 3px var(--amber-50)' : 'var(--shadow-xs)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 8
      }
    }, /*#__PURE__*/React.createElement(Badge, {
      tone: meta.tone,
      dot: true
    }, meta.label), rec.rfi && /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 12,
        fontWeight: 600,
        color: 'var(--text-muted)'
      }
    }, rec.rfi), /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto',
        fontSize: 12,
        color: 'var(--text-muted)'
      }
    }, rec.time)), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 15,
        fontWeight: 600,
        lineHeight: 1.3,
        letterSpacing: '-0.01em'
      }
    }, rec.title), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        color: 'var(--text-muted)'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "mic",
      size: 14
    }), /*#__PURE__*/React.createElement(Waveform, {
      bars: 11,
      seed: rec.id.length,
      color: "var(--n-300)",
      height: 16,
      barWidth: 3,
      gap: 2
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 11
      }
    }, rec.dur), rec.status === 'responded' && /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto',
        display: 'flex',
        alignItems: 'center',
        gap: 5,
        color: 'var(--green-600)',
        fontSize: 12,
        fontWeight: 600
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "check-circle",
      size: 14
    }), " Answered"), (rec.status === 'pending' || rec.status === 'submitted') && rec.ballInCourt && /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto',
        fontSize: 11.5,
        color: 'var(--text-secondary)',
        whiteSpace: 'nowrap',
        flexShrink: 0,
        paddingLeft: 8
      }
    }, "Ball in court: ", rec.ballInCourt), needsSync && /*#__PURE__*/React.createElement(Icon, {
      name: "chevron-right",
      size: 18,
      style: {
        marginLeft: 'auto'
      },
      color: "var(--amber-600)"
    })));
  }
  function RecordsTab({
    records,
    onOpen
  }) {
    const active = records.filter(r => r.status !== 'responded');
    const closed = records.filter(r => r.status === 'responded');
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--bg)'
      }
    }, /*#__PURE__*/React.createElement(AppHeader, {
      title: "Records",
      subtitle: `${records.length} voice notes`,
      right: /*#__PURE__*/React.createElement("button", {
        style: {
          width: 36,
          height: 36,
          borderRadius: 'var(--radius-md)',
          border: '1px solid var(--border)',
          background: 'var(--surface)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          color: 'var(--text-secondary)',
          cursor: 'pointer'
        }
      }, /*#__PURE__*/React.createElement(Icon, {
        name: "filter",
        size: 17
      }))
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        overflow: 'auto',
        padding: '14px 18px 24px',
        display: 'flex',
        flexDirection: 'column',
        gap: 10
      }
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 2
      }
    }, "Active"), active.map(r => /*#__PURE__*/React.createElement(Row, {
      key: r.id,
      rec: r,
      onOpen: onOpen
    })), closed.length > 0 && /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginTop: 10,
        marginBottom: 2
      }
    }, "Closed"), closed.map(r => /*#__PURE__*/React.createElement(Row, {
      key: r.id,
      rec: r,
      onOpen: onOpen
    }))));
  }
  window.ObliApp = window.ObliApp || {};
  window.ObliApp.RecordsTab = RecordsTab;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/RecordsTab.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/ReviewRFI.jsx
try { (() => {
// ui_kits/mobile/ReviewRFI.jsx — AI review + submit-to-Procore flow
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Button,
    Input,
    Badge,
    Switch,
    Icon,
    Avatar,
    Waveform
  } = O;
  const {
    RFI_FIELDS,
    ObliMark,
    MiniSelect
  } = window.ObliApp;

  // ---- analyzing splash ----
  function Analyzing({
    onDone,
    dur
  }) {
    const STEPS = ['Transcribing audio', 'Detecting action', 'Matching project data', 'Filling RFI fields'];
    const [step, setStep] = React.useState(0);
    React.useEffect(() => {
      if (step >= STEPS.length) {
        const t = setTimeout(onDone, 450);
        return () => clearTimeout(t);
      }
      const t = setTimeout(() => setStep(s => s + 1), 620);
      return () => clearTimeout(t);
    }, [step]);
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        background: 'var(--bg)',
        padding: '0 36px'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 64,
        height: 64,
        borderRadius: 18,
        background: 'var(--n-950)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        animation: 'obli-breathe 1.6s var(--ease-standard) infinite'
      }
    }, /*#__PURE__*/React.createElement("img", {
      src: "../../assets/obli-mark.png",
      alt: "Obli",
      style: {
        width: 40,
        height: 40
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 22,
        fontSize: 19,
        fontWeight: 700,
        letterSpacing: '-0.02em'
      }
    }, "Obli is on it"), /*#__PURE__*/React.createElement(Waveform, {
      live: true,
      bars: 20,
      color: "var(--amber-500)",
      height: 28,
      barWidth: 3,
      gap: 3,
      style: {
        marginTop: 18
      }
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 26,
        width: '100%',
        maxWidth: 260,
        display: 'flex',
        flexDirection: 'column',
        gap: 12
      }
    }, STEPS.map((s, i) => /*#__PURE__*/React.createElement("div", {
      key: s,
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        opacity: i <= step ? 1 : 0.35,
        transition: 'opacity var(--dur-base)'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 20,
        height: 20,
        borderRadius: '50%',
        flexShrink: 0,
        background: i < step ? 'var(--green-500)' : 'var(--surface-2)',
        border: i < step ? 'none' : '1px solid var(--border-strong)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center'
      }
    }, i < step ? /*#__PURE__*/React.createElement(Icon, {
      name: "check",
      size: 12,
      color: "#fff",
      strokeWidth: 3
    }) : i === step ? /*#__PURE__*/React.createElement("span", {
      style: {
        width: 7,
        height: 7,
        borderRadius: '50%',
        background: 'var(--amber-500)'
      }
    }) : null), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 14,
        color: i <= step ? 'var(--text)' : 'var(--text-muted)',
        fontWeight: i === step ? 600 : 400,
        whiteSpace: 'nowrap'
      }
    }, s)))));
  }

  // ---- a read row for AI-filled meta ----
  function MetaRow({
    label,
    value
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'flex-start',
        gap: 10,
        padding: '10px 0',
        borderBottom: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        minWidth: 0
      }
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 3
      }
    }, label), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 14.5,
        color: 'var(--text)',
        lineHeight: 1.35
      }
    }, value)), /*#__PURE__*/React.createElement("span", {
      style: {
        marginTop: 14
      }
    }, /*#__PURE__*/React.createElement(ObliMark, {
      size: 15
    })));
  }
  function FieldLabel({
    children,
    req
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 5,
        marginBottom: 6
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-label",
      style: {
        whiteSpace: 'nowrap'
      }
    }, children), req && /*#__PURE__*/React.createElement("span", {
      style: {
        color: 'var(--red-500)',
        fontSize: 12,
        lineHeight: 1
      }
    }, "*"));
  }
  function Review({
    dur,
    onBack,
    onSubmit
  }) {
    const F = RFI_FIELDS;
    const [subject, setSubject] = React.useState(F.subject.value);
    const [rfiManager, setRfiManager] = React.useState('');
    const [contractor, setContractor] = React.useState('');
    const [costCode, setCostCode] = React.useState('');
    const [stage, setStage] = React.useState('');
    const [priv, setPriv] = React.useState(false);
    const missingRequired = (subject ? 0 : 1) + (rfiManager ? 0 : 1);
    const voiceCount = Object.values(F).filter(f => f.source === 'voice').length;
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--bg)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '52px 16px 12px',
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        background: 'var(--surface)',
        borderBottom: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement("button", {
      onClick: onBack,
      style: {
        background: 'transparent',
        border: 'none',
        cursor: 'pointer',
        color: 'var(--text-secondary)',
        display: 'flex',
        padding: 4
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "x",
      size: 20
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        lineHeight: 1.15
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontWeight: 800,
        fontSize: 17,
        letterSpacing: '-0.02em'
      }
    }, "Review RFI"), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, "New RFI \xB7 Draft")), /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto'
      }
    }, /*#__PURE__*/React.createElement(Badge, {
      tone: "amber",
      dot: true
    }, "Draft"))), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        overflow: 'auto',
        padding: '14px 18px 150px'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        gap: 11,
        padding: '13px 14px',
        background: 'var(--amber-50)',
        border: '1px solid var(--amber-200)',
        borderRadius: 'var(--radius-lg)',
        marginBottom: 18
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 26,
        height: 26,
        borderRadius: 7,
        background: 'var(--n-950)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement("img", {
      src: "../../assets/obli-mark.png",
      alt: "Obli",
      style: {
        width: 17,
        height: 17
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 13,
        lineHeight: 1.45,
        color: 'var(--amber-900)'
      }
    }, "Obli filled ", /*#__PURE__*/React.createElement("b", null, voiceCount, " fields"), " from your ", dur, " note.", ' ', missingRequired > 0 ? /*#__PURE__*/React.createElement("span", null, /*#__PURE__*/React.createElement("b", null, missingRequired, " required field", missingRequired > 1 ? 's' : ''), " still need", missingRequired > 1 ? '' : 's', " you.") : /*#__PURE__*/React.createElement("span", null, "All required fields are ready."))), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: '11px 14px',
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-lg)',
        marginBottom: 20
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 36,
        height: 36,
        borderRadius: '50%',
        background: 'var(--green-500)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "play",
      size: 15,
      color: "#fff"
    })), /*#__PURE__*/React.createElement(Waveform, {
      bars: 24,
      seed: 5,
      color: "var(--amber-500)",
      height: 28,
      barWidth: 3,
      gap: 3
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        marginLeft: 'auto',
        fontSize: 12,
        color: 'var(--text-muted)'
      }
    }, dur)), /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 12,
        color: 'var(--text-secondary)'
      }
    }, "Request"), /*#__PURE__*/React.createElement("div", {
      style: {
        marginBottom: 6
      }
    }, /*#__PURE__*/React.createElement(FieldLabel, {
      req: true
    }, "Subject"), /*#__PURE__*/React.createElement("div", {
      style: {
        position: 'relative'
      }
    }, /*#__PURE__*/React.createElement(Input, {
      value: subject,
      onChange: e => setSubject(e.target.value),
      style: {
        paddingRight: 40
      }
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        position: 'absolute',
        right: 12,
        top: 14
      }
    }, /*#__PURE__*/React.createElement(ObliMark, {
      size: 16
    })))), /*#__PURE__*/React.createElement("div", {
      style: {
        marginBottom: 18
      }
    }, /*#__PURE__*/React.createElement(FieldLabel, {
      req: true
    }, "Question"), /*#__PURE__*/React.createElement("div", {
      style: {
        position: 'relative'
      }
    }, /*#__PURE__*/React.createElement("textarea", {
      defaultValue: F.question.value,
      rows: 5,
      className: "obli-input",
      style: {
        width: '100%',
        padding: '12px 14px',
        fontFamily: 'var(--font-sans)',
        fontSize: 15,
        lineHeight: 1.5,
        color: 'var(--text)',
        background: 'var(--surface)',
        border: '1px solid var(--border-strong)',
        borderRadius: 'var(--radius-md)',
        resize: 'none'
      }
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        position: 'absolute',
        right: 12,
        top: 12
      }
    }, /*#__PURE__*/React.createElement(ObliMark, {
      size: 16
    })))), /*#__PURE__*/React.createElement("div", {
      style: {
        border: '1px solid var(--amber-300)',
        borderRadius: 'var(--radius-lg)',
        overflow: 'hidden',
        marginBottom: 20
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '10px 14px',
        background: 'var(--amber-50)',
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        borderBottom: '1px solid var(--amber-200)'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "alert-triangle",
      size: 15,
      color: "var(--amber-700)"
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 13,
        fontWeight: 700,
        color: 'var(--amber-900)',
        whiteSpace: 'nowrap'
      }
    }, "Needs your input"), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        marginLeft: 'auto',
        fontSize: 11,
        color: 'var(--amber-700)',
        whiteSpace: 'nowrap',
        flexShrink: 0
      }
    }, rfiManager ? '0 left' : '1 left')), /*#__PURE__*/React.createElement("div", {
      style: {
        padding: 14,
        display: 'flex',
        flexDirection: 'column',
        gap: 14,
        background: 'var(--surface)'
      }
    }, /*#__PURE__*/React.createElement("div", null, /*#__PURE__*/React.createElement(FieldLabel, {
      req: true
    }, "RFI Manager"), /*#__PURE__*/React.createElement(MiniSelect, {
      value: rfiManager,
      placeholder: "Select a person",
      options: F.rfiManager.options,
      onChange: setRfiManager,
      invalid: !rfiManager
    })), /*#__PURE__*/React.createElement("div", null, /*#__PURE__*/React.createElement(FieldLabel, null, "Responsible Contractor"), /*#__PURE__*/React.createElement(MiniSelect, {
      value: contractor,
      placeholder: "Select a vendor",
      options: F.contractor.options,
      onChange: setContractor
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        gap: 12
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1
      }
    }, /*#__PURE__*/React.createElement(FieldLabel, null, "Cost Code"), /*#__PURE__*/React.createElement(MiniSelect, {
      value: costCode,
      placeholder: "Select",
      options: F.costCode.options,
      onChange: setCostCode
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1
      }
    }, /*#__PURE__*/React.createElement(FieldLabel, null, "RFI Stage"), /*#__PURE__*/React.createElement(MiniSelect, {
      value: stage,
      placeholder: "Select",
      options: F.stage.options,
      onChange: setStage
    }))), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        paddingTop: 2
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 14,
        color: 'var(--text)'
      }
    }, "Private"), /*#__PURE__*/React.createElement(Switch, {
      checked: priv,
      onChange: setPriv
    })))), /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 4,
        color: 'var(--text-secondary)'
      }
    }, "From your voice note"), /*#__PURE__*/React.createElement("div", {
      style: {
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-lg)',
        padding: '2px 14px',
        marginBottom: 8
      }
    }, /*#__PURE__*/React.createElement(MetaRow, {
      label: "Number (suggested)",
      value: F.number.value
    }), /*#__PURE__*/React.createElement(MetaRow, {
      label: "Due Date",
      value: F.dueDate.value
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '10px 0',
        borderBottom: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1
      }
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 4
      }
    }, "Assignees"), /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'inline-flex',
        alignItems: 'center',
        gap: 7,
        fontSize: 14.5
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: "Elena Voss",
      size: 22
    }), " Elena Voss")), /*#__PURE__*/React.createElement(ObliMark, {
      size: 15
    })), /*#__PURE__*/React.createElement(MetaRow, {
      label: "Location",
      value: F.location.value
    }), /*#__PURE__*/React.createElement(MetaRow, {
      label: "Specification",
      value: F.spec.value
    }), /*#__PURE__*/React.createElement(MetaRow, {
      label: "Drawing Number",
      value: F.drawing.value
    }), /*#__PURE__*/React.createElement(MetaRow, {
      label: "Reference",
      value: F.reference.value
    }), /*#__PURE__*/React.createElement(MetaRow, {
      label: "Schedule Impact",
      value: F.schedule.value
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'flex-start',
        gap: 10,
        padding: '10px 0'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1
      }
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-label",
      style: {
        marginBottom: 3
      }
    }, "Cost Impact"), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 14.5
      }
    }, F.cost.value)), /*#__PURE__*/React.createElement("span", {
      style: {
        marginTop: 4
      }
    }, /*#__PURE__*/React.createElement(ObliMark, {
      size: 15
    })))), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 11.5,
        color: 'var(--text-muted)',
        textAlign: 'center',
        padding: '4px 0'
      }
    }, "Tap any field to edit before submitting.")), /*#__PURE__*/React.createElement("div", {
      style: {
        position: 'absolute',
        bottom: 0,
        left: 0,
        right: 0,
        padding: '14px 18px 30px',
        background: 'var(--surface)',
        borderTop: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement(Button, {
      variant: "primary",
      size: "lg",
      block: true,
      disabled: missingRequired > 0,
      onClick: () => onSubmit({
        rfiManager
      }),
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "arrow-up-right",
        size: 18
      })
    }, missingRequired > 0 ? `Add ${missingRequired} required field${missingRequired > 1 ? 's' : ''}` : 'Accept & submit to Procore')));
  }
  function ReviewRFI({
    dur,
    onBack,
    onSubmit
  }) {
    const [phase, setPhase] = React.useState('analyzing');
    if (phase === 'analyzing') return /*#__PURE__*/React.createElement(Analyzing, {
      dur: dur,
      onDone: () => setPhase('review')
    });
    return /*#__PURE__*/React.createElement(Review, {
      dur: dur,
      onBack: onBack,
      onSubmit: onSubmit
    });
  }
  window.ObliApp = window.ObliApp || {};
  window.ObliApp.ReviewRFI = ReviewRFI;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/ReviewRFI.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/RfiStatus.jsx
try { (() => {
// ui_kits/mobile/RfiStatus.jsx — submission + response tracking
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Button,
    Badge,
    Avatar,
    Icon,
    Waveform
  } = O;
  const {
    STATUS_META
  } = window.ObliApp;
  function Submitting({
    onDone
  }) {
    React.useEffect(() => {
      const t = setTimeout(onDone, 1400);
      return () => clearTimeout(t);
    }, []);
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        background: 'var(--bg)',
        gap: 18
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 56,
        height: 56,
        borderRadius: '50%',
        border: '3px solid var(--amber-200)',
        borderTopColor: 'var(--amber-500)',
        animation: 'obli-spin 0.8s linear infinite'
      }
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 16,
        fontWeight: 700
      }
    }, "Submitting to Procore\u2026"), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 12,
        color: 'var(--text-muted)'
      }
    }, "Mercer Tower \xB7 RFIs"));
  }
  function Node({
    done,
    current,
    title,
    children,
    last
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        gap: 14
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 26,
        height: 26,
        borderRadius: '50%',
        flexShrink: 0,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: done ? 'var(--green-500)' : current ? 'var(--amber-500)' : 'var(--surface-2)',
        border: done || current ? 'none' : '1px solid var(--border-strong)'
      }
    }, done ? /*#__PURE__*/React.createElement(Icon, {
      name: "check",
      size: 14,
      color: "#fff",
      strokeWidth: 3
    }) : current ? /*#__PURE__*/React.createElement("span", {
      style: {
        width: 8,
        height: 8,
        borderRadius: '50%',
        background: 'var(--n-950)'
      }
    }) : null), !last && /*#__PURE__*/React.createElement("span", {
      style: {
        width: 2,
        flex: 1,
        minHeight: 26,
        background: done ? 'var(--green-500)' : 'var(--border)',
        marginTop: 2
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        paddingBottom: last ? 0 : 20,
        flex: 1
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 14.5,
        fontWeight: 600,
        color: done || current ? 'var(--text)' : 'var(--text-muted)'
      }
    }, title), children));
  }
  function RfiStatus({
    rec,
    justSubmitted,
    onBack
  }) {
    const [phase, setPhase] = React.useState(justSubmitted ? 'submitting' : 'done');
    if (phase === 'submitting') return /*#__PURE__*/React.createElement(Submitting, {
      onDone: () => setPhase('done')
    });
    const status = justSubmitted ? 'pending' : rec.status;
    const meta = STATUS_META[status];
    const submitted = ['submitted', 'pending', 'responded'].includes(status);
    const responded = status === 'responded';
    return /*#__PURE__*/React.createElement("div", {
      style: {
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--bg)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '52px 16px 14px',
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        background: 'var(--surface)',
        borderBottom: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement("button", {
      onClick: onBack,
      style: {
        background: 'transparent',
        border: 'none',
        cursor: 'pointer',
        color: 'var(--text-secondary)',
        display: 'flex',
        padding: 4
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "chevron-down",
      size: 22,
      style: {
        transform: 'rotate(90deg)'
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        lineHeight: 1.15
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontWeight: 800,
        fontSize: 17,
        letterSpacing: '-0.02em'
      }
    }, rec.rfi || 'RFI-0429'), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, "Mercer Tower \xB7 RFIs")), /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto'
      }
    }, /*#__PURE__*/React.createElement(Badge, {
      tone: meta.tone,
      dot: true
    }, meta.label))), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        overflow: 'auto',
        padding: '18px 20px 30px'
      }
    }, justSubmitted && /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '12px 14px',
        background: 'var(--success-bg)',
        border: '1px solid var(--green-100)',
        borderRadius: 'var(--radius-lg)',
        marginBottom: 20
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "check-circle",
      size: 20,
      color: "var(--green-600)"
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 13.5,
        fontWeight: 600,
        color: 'var(--green-700)'
      }
    }, "RFI-0429 created in Procore")), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 17,
        fontWeight: 700,
        letterSpacing: '-0.01em',
        lineHeight: 1.3,
        marginBottom: 18
      }
    }, rec.title), /*#__PURE__*/React.createElement(Node, {
      done: true,
      title: "Captured from voice note"
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        marginTop: 8
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "mic",
      size: 13,
      color: "var(--text-muted)"
    }), /*#__PURE__*/React.createElement(Waveform, {
      bars: 14,
      seed: rec.id.length,
      color: "var(--n-300)",
      height: 14,
      barWidth: 2,
      gap: 2
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, rec.dur))), /*#__PURE__*/React.createElement(Node, {
      done: true,
      title: "Submitted to Procore"
    }, /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 11.5,
        color: 'var(--text-muted)',
        marginTop: 3
      }
    }, rec.time === 'Just now' || justSubmitted ? 'Just now' : rec.time)), /*#__PURE__*/React.createElement(Node, {
      done: responded,
      current: !responded,
      title: responded ? 'Response received' : 'Awaiting response',
      last: true
    }, !responded && /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        marginTop: 8,
        padding: '8px 11px',
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-md)'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 12,
        color: 'var(--text-secondary)',
        whiteSpace: 'nowrap'
      }
    }, "Ball in court"), /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto',
        display: 'inline-flex',
        alignItems: 'center',
        gap: 6,
        fontSize: 13,
        fontWeight: 600,
        whiteSpace: 'nowrap',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: rec.ballInCourt || 'Elena Voss',
      size: 20
    }), rec.ballInCourt || 'Elena Voss')), responded && /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 10,
        padding: '12px 13px',
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-md)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        marginBottom: 8
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: rec.respondedBy || 'Tom Hale',
      size: 22
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 13,
        fontWeight: 600
      }
    }, rec.respondedBy || 'Tom Hale'), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        marginLeft: 'auto',
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, rec.time)), /*#__PURE__*/React.createElement("p", {
      style: {
        fontSize: 13.5,
        lineHeight: 1.5,
        color: 'var(--text-secondary)'
      }
    }, rec.response)))), /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '12px 18px 30px',
        borderTop: '1px solid var(--border)',
        background: 'var(--surface)',
        display: 'flex',
        gap: 10
      }
    }, /*#__PURE__*/React.createElement(Button, {
      variant: "secondary",
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "link",
        size: 16
      })
    }, "Open in Procore"), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1
      }
    }, /*#__PURE__*/React.createElement(Button, {
      variant: "primary",
      block: true,
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: responded ? 'check' : 'bell',
        size: 16
      })
    }, responded ? 'Mark closed' : 'Notify ball-in-court'))));
  }
  window.ObliApp = window.ObliApp || {};
  window.ObliApp.RfiStatus = RfiStatus;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/RfiStatus.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/data.jsx
try { (() => {
// ui_kits/mobile/data.jsx — Obli field app data model
(function () {
  const PROJECT = {
    name: 'Mercer Tower',
    code: '1234',
    tool: 'RFIs',
    sub: 'Sandbox Test Project'
  };
  const TRANSCRIPT = "North stair landing — we've got a rebar conflict at grid C4, level two. The number five bars from the shear wall are landing right where the stair stringer connects. Need engineering to confirm the revised layout before we pour Thursday.";

  // RFI draft Obli generates from the voice note above.
  // source: 'voice' (high confidence), 'suggested' (auto), 'needs' (user must fill)
  // req: required field (red asterisk in Procore)
  const RFI_FIELDS = {
    subject: {
      label: 'Subject',
      value: 'Rebar conflict at north stair landing — Grid C4',
      source: 'voice',
      req: true,
      type: 'text'
    },
    question: {
      label: 'Question',
      value: "The #5 bars from the shear wall conflict with the stair stringer connection at the north stair landing (Grid C4, Level 2). Please confirm the revised rebar layout before the scheduled pour on Thursday.",
      source: 'voice',
      req: true,
      type: 'area'
    },
    number: {
      label: 'Number',
      value: '1',
      source: 'suggested',
      req: true,
      type: 'text'
    },
    dueDate: {
      label: 'Due Date',
      value: '06 / 14 / 2026',
      source: 'voice',
      req: true,
      type: 'text'
    },
    assignees: {
      label: 'Assignees',
      value: 'Elena Voss',
      source: 'voice',
      req: true,
      type: 'person'
    },
    rfiManager: {
      label: 'RFI Manager',
      value: '',
      source: 'needs',
      req: true,
      type: 'person',
      options: ['Sam Carter (you)', 'Priya Nair', 'Dana Liu']
    },
    location: {
      label: 'Location',
      value: 'Grid C4 · Level 2',
      source: 'voice',
      req: false,
      type: 'text'
    },
    spec: {
      label: 'Specification',
      value: '03 30 00 — Cast-in-Place Concrete',
      source: 'voice',
      req: false,
      type: 'text'
    },
    drawing: {
      label: 'Drawing Number',
      value: 'S-204',
      source: 'voice',
      req: false,
      type: 'text'
    },
    reference: {
      label: 'Reference',
      value: 'S-204 Rev 3',
      source: 'voice',
      req: false,
      type: 'text'
    },
    schedule: {
      label: 'Schedule Impact',
      value: 'Yes — pour at risk',
      source: 'voice',
      req: false,
      type: 'text'
    },
    cost: {
      label: 'Cost Impact',
      value: 'Yes — TBD',
      source: 'voice',
      req: false,
      type: 'text'
    },
    contractor: {
      label: 'Responsible Contractor',
      value: '',
      source: 'needs',
      req: false,
      type: 'text',
      options: ['Apex Concrete', 'Ironclad Rebar Co.', 'Meridian Steel']
    },
    costCode: {
      label: 'Cost Code',
      value: '',
      source: 'needs',
      req: false,
      type: 'text',
      options: ['03-300 Concrete', '05-120 Structural Steel', '01-000 General']
    },
    stage: {
      label: 'RFI Stage',
      value: '',
      source: 'needs',
      req: false,
      type: 'text',
      options: ['Design', 'Construction', 'Closeout']
    }
  };

  // Seed recordings for the Records tab — varied statuses.
  const RECORDINGS = [{
    id: 'rec-3',
    title: 'Door 2-114 swing clashes with electrical panel',
    dur: '0:42',
    time: '2h ago',
    status: 'pending',
    rfi: 'RFI-0427',
    ballInCourt: 'Elena Voss',
    loc: 'Grid B2 · L2'
  }, {
    id: 'rec-2',
    title: 'Confirm slab edge elevation at curtain wall',
    dur: '0:28',
    time: 'Yesterday',
    status: 'responded',
    rfi: 'RFI-0425',
    respondedBy: 'Tom Hale',
    loc: 'Grid A1 · L3',
    response: 'Revised slab edge to EL +124\u2032-6\u2033. See SK-12 attached. Proceed with formwork.'
  }, {
    id: 'rec-1',
    title: 'Sleeve sizes for mechanical risers',
    dur: '0:51',
    time: '2d ago',
    status: 'submitted',
    rfi: 'RFI-0421',
    ballInCourt: 'Tom Hale',
    loc: 'Riser 3'
  }];
  const STATUS_META = {
    new: {
      tone: 'neutral',
      label: 'Not synced'
    },
    analyzing: {
      tone: 'amber',
      label: 'Analyzing'
    },
    draft: {
      tone: 'amber',
      label: 'Draft RFI'
    },
    submitted: {
      tone: 'synced',
      label: 'Submitted'
    },
    pending: {
      tone: 'pending',
      label: 'Awaiting response'
    },
    responded: {
      tone: 'answered',
      label: 'Responded'
    }
  };
  window.ObliApp = window.ObliApp || {};
  Object.assign(window.ObliApp, {
    PROJECT,
    TRANSCRIPT,
    RFI_FIELDS,
    RECORDINGS,
    STATUS_META
  });
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/data.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/ios-frame.jsx
try { (() => {
// @ds-adherence-ignore -- omelette starter scaffold (raw elements/hex/px by design)

/* BEGIN USAGE */
// iOS.jsx — Simplified iOS 26 (Liquid Glass) device frame
// Based on the iOS 26 UI Kit + Figma status bar spec. No assets, no deps.
// Exports (to window): IOSDevice, IOSStatusBar, IOSNavBar, IOSGlassPill, IOSList, IOSListRow, IOSKeyboard
//
// Usage — wrap your screen content in <IOSDevice> to get the bezel, status bar
// and home indicator (props: title, dark, keyboard):
//
//   <IOSDevice title="Settings">
//     ...your screen content...
//   </IOSDevice>
//   <IOSDevice dark title="Search" keyboard>…</IOSDevice>
/* END USAGE */

// ─────────────────────────────────────────────────────────────
// Status bar
// ─────────────────────────────────────────────────────────────
function IOSStatusBar({
  dark = false,
  time = '9:41'
}) {
  const c = dark ? '#fff' : '#000';
  return /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      gap: 154,
      alignItems: 'center',
      justifyContent: 'center',
      padding: '21px 24px 19px',
      boxSizing: 'border-box',
      position: 'relative',
      zIndex: 20,
      width: '100%'
    }
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      flex: 1,
      height: 22,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      paddingTop: 1.5
    }
  }, /*#__PURE__*/React.createElement("span", {
    style: {
      fontFamily: '-apple-system, "SF Pro", system-ui',
      fontWeight: 590,
      fontSize: 17,
      lineHeight: '22px',
      color: c
    }
  }, time)), /*#__PURE__*/React.createElement("div", {
    style: {
      flex: 1,
      height: 22,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 7,
      paddingTop: 1,
      paddingRight: 1
    }
  }, /*#__PURE__*/React.createElement("svg", {
    width: "19",
    height: "12",
    viewBox: "0 0 19 12"
  }, /*#__PURE__*/React.createElement("rect", {
    x: "0",
    y: "7.5",
    width: "3.2",
    height: "4.5",
    rx: "0.7",
    fill: c
  }), /*#__PURE__*/React.createElement("rect", {
    x: "4.8",
    y: "5",
    width: "3.2",
    height: "7",
    rx: "0.7",
    fill: c
  }), /*#__PURE__*/React.createElement("rect", {
    x: "9.6",
    y: "2.5",
    width: "3.2",
    height: "9.5",
    rx: "0.7",
    fill: c
  }), /*#__PURE__*/React.createElement("rect", {
    x: "14.4",
    y: "0",
    width: "3.2",
    height: "12",
    rx: "0.7",
    fill: c
  })), /*#__PURE__*/React.createElement("svg", {
    width: "17",
    height: "12",
    viewBox: "0 0 17 12"
  }, /*#__PURE__*/React.createElement("path", {
    d: "M8.5 3.2C10.8 3.2 12.9 4.1 14.4 5.6L15.5 4.5C13.7 2.7 11.2 1.5 8.5 1.5C5.8 1.5 3.3 2.7 1.5 4.5L2.6 5.6C4.1 4.1 6.2 3.2 8.5 3.2Z",
    fill: c
  }), /*#__PURE__*/React.createElement("path", {
    d: "M8.5 6.8C9.9 6.8 11.1 7.3 12 8.2L13.1 7.1C11.8 5.9 10.2 5.1 8.5 5.1C6.8 5.1 5.2 5.9 3.9 7.1L5 8.2C5.9 7.3 7.1 6.8 8.5 6.8Z",
    fill: c
  }), /*#__PURE__*/React.createElement("circle", {
    cx: "8.5",
    cy: "10.5",
    r: "1.5",
    fill: c
  })), /*#__PURE__*/React.createElement("svg", {
    width: "27",
    height: "13",
    viewBox: "0 0 27 13"
  }, /*#__PURE__*/React.createElement("rect", {
    x: "0.5",
    y: "0.5",
    width: "23",
    height: "12",
    rx: "3.5",
    stroke: c,
    strokeOpacity: "0.35",
    fill: "none"
  }), /*#__PURE__*/React.createElement("rect", {
    x: "2",
    y: "2",
    width: "20",
    height: "9",
    rx: "2",
    fill: c
  }), /*#__PURE__*/React.createElement("path", {
    d: "M25 4.5V8.5C25.8 8.2 26.5 7.2 26.5 6.5C26.5 5.8 25.8 4.8 25 4.5Z",
    fill: c,
    fillOpacity: "0.4"
  }))));
}

// ─────────────────────────────────────────────────────────────
// Liquid glass pill — blur + tint + shine
// ─────────────────────────────────────────────────────────────
function IOSGlassPill({
  children,
  dark = false,
  style = {}
}) {
  return /*#__PURE__*/React.createElement("div", {
    style: {
      height: 44,
      minWidth: 44,
      borderRadius: 9999,
      position: 'relative',
      overflow: 'hidden',
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      boxShadow: dark ? '0 2px 6px rgba(0,0,0,0.35), 0 6px 16px rgba(0,0,0,0.2)' : '0 1px 3px rgba(0,0,0,0.07), 0 3px 10px rgba(0,0,0,0.06)',
      ...style
    }
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      inset: 0,
      borderRadius: 9999,
      backdropFilter: 'blur(12px) saturate(180%)',
      WebkitBackdropFilter: 'blur(12px) saturate(180%)',
      background: dark ? 'rgba(120,120,128,0.28)' : 'rgba(255,255,255,0.5)'
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      inset: 0,
      borderRadius: 9999,
      boxShadow: dark ? 'inset 1.5px 1.5px 1px rgba(255,255,255,0.15), inset -1px -1px 1px rgba(255,255,255,0.08)' : 'inset 1.5px 1.5px 1px rgba(255,255,255,0.7), inset -1px -1px 1px rgba(255,255,255,0.4)',
      border: dark ? '0.5px solid rgba(255,255,255,0.15)' : '0.5px solid rgba(0,0,0,0.06)'
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'relative',
      zIndex: 1,
      display: 'flex',
      alignItems: 'center',
      padding: '0 4px'
    }
  }, children));
}

// ─────────────────────────────────────────────────────────────
// Navigation bar — glass pills + large title
// ─────────────────────────────────────────────────────────────
function IOSNavBar({
  title = 'Title',
  dark = false,
  trailingIcon = true
}) {
  const muted = dark ? 'rgba(255,255,255,0.6)' : '#404040';
  const text = dark ? '#fff' : '#000';
  const pillIcon = content => /*#__PURE__*/React.createElement(IOSGlassPill, {
    dark: dark
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      width: 36,
      height: 36,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center'
    }
  }, content));
  return /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      flexDirection: 'column',
      gap: 10,
      paddingTop: 62,
      paddingBottom: 10,
      position: 'relative',
      zIndex: 5
    }
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'space-between',
      padding: '0 16px'
    }
  }, pillIcon(/*#__PURE__*/React.createElement("svg", {
    width: "12",
    height: "20",
    viewBox: "0 0 12 20",
    fill: "none",
    style: {
      marginLeft: -1
    }
  }, /*#__PURE__*/React.createElement("path", {
    d: "M10 2L2 10l8 8",
    stroke: muted,
    strokeWidth: "2.5",
    strokeLinecap: "round",
    strokeLinejoin: "round"
  }))), trailingIcon && pillIcon(/*#__PURE__*/React.createElement("svg", {
    width: "22",
    height: "6",
    viewBox: "0 0 22 6"
  }, /*#__PURE__*/React.createElement("circle", {
    cx: "3",
    cy: "3",
    r: "2.5",
    fill: muted
  }), /*#__PURE__*/React.createElement("circle", {
    cx: "11",
    cy: "3",
    r: "2.5",
    fill: muted
  }), /*#__PURE__*/React.createElement("circle", {
    cx: "19",
    cy: "3",
    r: "2.5",
    fill: muted
  })))), /*#__PURE__*/React.createElement("div", {
    style: {
      padding: '0 16px',
      fontFamily: '-apple-system, system-ui',
      fontSize: 34,
      fontWeight: 700,
      lineHeight: '41px',
      color: text,
      letterSpacing: 0.4
    }
  }, title));
}

// ─────────────────────────────────────────────────────────────
// Grouped list (inset card, r:26) + row (52px)
// ─────────────────────────────────────────────────────────────
function IOSListRow({
  title,
  detail,
  icon,
  chevron = true,
  isLast = false,
  dark = false
}) {
  const text = dark ? '#fff' : '#000';
  const sec = dark ? 'rgba(235,235,245,0.6)' : 'rgba(60,60,67,0.6)';
  const ter = dark ? 'rgba(235,235,245,0.3)' : 'rgba(60,60,67,0.3)';
  const sep = dark ? 'rgba(84,84,88,0.65)' : 'rgba(60,60,67,0.12)';
  return /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      alignItems: 'center',
      minHeight: 52,
      padding: '0 16px',
      position: 'relative',
      fontFamily: '-apple-system, system-ui',
      fontSize: 17,
      letterSpacing: -0.43
    }
  }, icon && /*#__PURE__*/React.createElement("div", {
    style: {
      width: 30,
      height: 30,
      borderRadius: 7,
      background: icon,
      marginRight: 12,
      flexShrink: 0
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      flex: 1,
      color: text
    }
  }, title), detail && /*#__PURE__*/React.createElement("span", {
    style: {
      color: sec,
      marginRight: 6
    }
  }, detail), chevron && /*#__PURE__*/React.createElement("svg", {
    width: "8",
    height: "14",
    viewBox: "0 0 8 14",
    style: {
      flexShrink: 0
    }
  }, /*#__PURE__*/React.createElement("path", {
    d: "M1 1l6 6-6 6",
    stroke: ter,
    strokeWidth: "2",
    fill: "none",
    strokeLinecap: "round",
    strokeLinejoin: "round"
  })), !isLast && /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      bottom: 0,
      right: 0,
      left: icon ? 58 : 16,
      height: 0.5,
      background: sep
    }
  }));
}
function IOSList({
  header,
  children,
  dark = false
}) {
  const hc = dark ? 'rgba(235,235,245,0.6)' : 'rgba(60,60,67,0.6)';
  const bg = dark ? '#1C1C1E' : '#fff';
  return /*#__PURE__*/React.createElement("div", null, header && /*#__PURE__*/React.createElement("div", {
    style: {
      fontFamily: '-apple-system, system-ui',
      fontSize: 13,
      color: hc,
      textTransform: 'uppercase',
      padding: '8px 36px 6px',
      letterSpacing: -0.08
    }
  }, header), /*#__PURE__*/React.createElement("div", {
    style: {
      background: bg,
      borderRadius: 26,
      margin: '0 16px',
      overflow: 'hidden'
    }
  }, children));
}

// ─────────────────────────────────────────────────────────────
// Device frame
// ─────────────────────────────────────────────────────────────
function IOSDevice({
  children,
  width = 402,
  height = 874,
  dark = false,
  title,
  keyboard = false
}) {
  return /*#__PURE__*/React.createElement("div", {
    style: {
      width,
      height,
      borderRadius: 48,
      overflow: 'hidden',
      position: 'relative',
      background: dark ? '#000' : '#F2F2F7',
      boxShadow: '0 40px 80px rgba(0,0,0,0.18), 0 0 0 1px rgba(0,0,0,0.12)',
      fontFamily: '-apple-system, system-ui, sans-serif',
      WebkitFontSmoothing: 'antialiased'
    }
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      top: 11,
      left: '50%',
      transform: 'translateX(-50%)',
      width: 126,
      height: 37,
      borderRadius: 24,
      background: '#000',
      zIndex: 50
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      top: 0,
      left: 0,
      right: 0,
      zIndex: 10
    }
  }, /*#__PURE__*/React.createElement(IOSStatusBar, {
    dark: dark
  })), /*#__PURE__*/React.createElement("div", {
    style: {
      height: '100%',
      display: 'flex',
      flexDirection: 'column'
    }
  }, title !== undefined && /*#__PURE__*/React.createElement(IOSNavBar, {
    title: title,
    dark: dark
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      flex: 1,
      overflow: 'auto'
    }
  }, children), keyboard && /*#__PURE__*/React.createElement(IOSKeyboard, {
    dark: dark
  })), /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      bottom: 0,
      left: 0,
      right: 0,
      zIndex: 60,
      height: 34,
      display: 'flex',
      justifyContent: 'center',
      alignItems: 'flex-end',
      paddingBottom: 8,
      pointerEvents: 'none'
    }
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      width: 139,
      height: 5,
      borderRadius: 100,
      background: dark ? 'rgba(255,255,255,0.7)' : 'rgba(0,0,0,0.25)'
    }
  })));
}

// ─────────────────────────────────────────────────────────────
// Keyboard — iOS 26 liquid glass
// ─────────────────────────────────────────────────────────────
function IOSKeyboard({
  dark = false
}) {
  const glyph = dark ? 'rgba(255,255,255,0.7)' : '#595959';
  const sugg = dark ? 'rgba(255,255,255,0.6)' : '#333';
  const keyBg = dark ? 'rgba(255,255,255,0.22)' : 'rgba(255,255,255,0.85)';

  // special-key icons
  const icons = {
    shift: /*#__PURE__*/React.createElement("svg", {
      width: "19",
      height: "17",
      viewBox: "0 0 19 17"
    }, /*#__PURE__*/React.createElement("path", {
      d: "M9.5 1L1 9.5h4.5V16h8V9.5H18L9.5 1z",
      fill: glyph
    })),
    del: /*#__PURE__*/React.createElement("svg", {
      width: "23",
      height: "17",
      viewBox: "0 0 23 17"
    }, /*#__PURE__*/React.createElement("path", {
      d: "M7 1h13a2 2 0 012 2v11a2 2 0 01-2 2H7l-6-7.5L7 1z",
      fill: "none",
      stroke: glyph,
      strokeWidth: "1.6",
      strokeLinejoin: "round"
    }), /*#__PURE__*/React.createElement("path", {
      d: "M10 5l7 7M17 5l-7 7",
      stroke: glyph,
      strokeWidth: "1.6",
      strokeLinecap: "round"
    })),
    ret: /*#__PURE__*/React.createElement("svg", {
      width: "20",
      height: "14",
      viewBox: "0 0 20 14"
    }, /*#__PURE__*/React.createElement("path", {
      d: "M18 1v6H4m0 0l4-4M4 7l4 4",
      fill: "none",
      stroke: "#fff",
      strokeWidth: "1.8",
      strokeLinecap: "round",
      strokeLinejoin: "round"
    }))
  };
  const key = (content, {
    w,
    flex,
    ret,
    fs = 25,
    k
  } = {}) => /*#__PURE__*/React.createElement("div", {
    key: k,
    style: {
      height: 42,
      borderRadius: 8.5,
      flex: flex ? 1 : undefined,
      width: w,
      minWidth: 0,
      background: ret ? '#08f' : keyBg,
      boxShadow: '0 1px 0 rgba(0,0,0,0.075)',
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      fontFamily: '-apple-system, "SF Compact", system-ui',
      fontSize: fs,
      fontWeight: 458,
      color: ret ? '#fff' : glyph
    }
  }, content);
  const row = (keys, pad = 0) => /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      gap: 6.5,
      justifyContent: 'center',
      padding: `0 ${pad}px`
    }
  }, keys.map(l => key(l, {
    flex: true,
    k: l
  })));
  return /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'relative',
      zIndex: 15,
      borderRadius: 27,
      overflow: 'hidden',
      padding: '11px 0 2px',
      display: 'flex',
      flexDirection: 'column',
      alignItems: 'center',
      boxShadow: dark ? '0 -2px 20px rgba(0,0,0,0.09)' : '0 -1px 6px rgba(0,0,0,0.018), 0 -3px 20px rgba(0,0,0,0.012)'
    }
  }, /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      inset: 0,
      borderRadius: 27,
      backdropFilter: 'blur(12px) saturate(180%)',
      WebkitBackdropFilter: 'blur(12px) saturate(180%)',
      background: dark ? 'rgba(120,120,128,0.14)' : 'rgba(255,255,255,0.25)'
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      position: 'absolute',
      inset: 0,
      borderRadius: 27,
      boxShadow: dark ? 'inset 1.5px 1.5px 1px rgba(255,255,255,0.15)' : 'inset 1.5px 1.5px 1px rgba(255,255,255,0.7), inset -1px -1px 1px rgba(255,255,255,0.4)',
      border: dark ? '0.5px solid rgba(255,255,255,0.15)' : '0.5px solid rgba(0,0,0,0.06)',
      pointerEvents: 'none'
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      gap: 20,
      alignItems: 'center',
      padding: '8px 22px 13px',
      width: '100%',
      boxSizing: 'border-box',
      position: 'relative'
    }
  }, ['"The"', 'the', 'to'].map((w, i) => /*#__PURE__*/React.createElement(React.Fragment, {
    key: i
  }, i > 0 && /*#__PURE__*/React.createElement("div", {
    style: {
      width: 1,
      height: 25,
      background: '#ccc',
      opacity: 0.3
    }
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      flex: 1,
      textAlign: 'center',
      fontFamily: '-apple-system, system-ui',
      fontSize: 17,
      color: sugg,
      letterSpacing: -0.43,
      lineHeight: '22px'
    }
  }, w)))), /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      flexDirection: 'column',
      gap: 13,
      padding: '0 6.5px',
      width: '100%',
      boxSizing: 'border-box',
      position: 'relative'
    }
  }, row(['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p']), row(['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'], 20), /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      gap: 14.25,
      alignItems: 'center'
    }
  }, key(icons.shift, {
    w: 45,
    k: 'shift'
  }), /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      gap: 6.5,
      flex: 1
    }
  }, ['z', 'x', 'c', 'v', 'b', 'n', 'm'].map(l => key(l, {
    flex: true,
    k: l
  }))), key(icons.del, {
    w: 45,
    k: 'del'
  })), /*#__PURE__*/React.createElement("div", {
    style: {
      display: 'flex',
      gap: 6,
      alignItems: 'center'
    }
  }, key('ABC', {
    w: 92.25,
    fs: 18,
    k: 'abc'
  }), key('', {
    flex: true,
    k: 'space'
  }), key(icons.ret, {
    w: 92.25,
    ret: true,
    k: 'ret'
  }))), /*#__PURE__*/React.createElement("div", {
    style: {
      height: 56,
      width: '100%',
      position: 'relative'
    }
  }));
}
Object.assign(window, {
  IOSDevice,
  IOSStatusBar,
  IOSNavBar,
  IOSGlassPill,
  IOSList,
  IOSListRow,
  IOSKeyboard
});
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/ios-frame.jsx", error: String((e && e.message) || e) }); }

// ui_kits/mobile/ui.jsx
try { (() => {
// ui_kits/mobile/ui.jsx — shared app primitives
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Icon,
    Avatar
  } = O;

  // Top app header with project context
  function AppHeader({
    title,
    subtitle,
    right,
    onBack
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '52px 18px 12px',
        display: 'flex',
        alignItems: 'center',
        gap: 11,
        background: 'var(--surface)',
        borderBottom: '1px solid var(--border)'
      }
    }, onBack ? /*#__PURE__*/React.createElement("button", {
      onClick: onBack,
      style: {
        background: 'transparent',
        border: 'none',
        cursor: 'pointer',
        color: 'var(--text-secondary)',
        display: 'flex',
        padding: 0,
        marginRight: 2
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "chevron-down",
      size: 24,
      style: {
        transform: 'rotate(90deg)'
      }
    })) : /*#__PURE__*/React.createElement("span", {
      style: {
        width: 30,
        height: 30,
        borderRadius: 8,
        background: 'var(--n-950)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement("img", {
      src: "../../assets/obli-mark.png",
      alt: "Obli",
      style: {
        width: 20,
        height: 20
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        lineHeight: 1.15,
        minWidth: 0
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontWeight: 800,
        fontSize: 18,
        letterSpacing: '-0.02em',
        whiteSpace: 'nowrap',
        overflow: 'hidden',
        textOverflow: 'ellipsis'
      }
    }, title), subtitle && /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)'
      }
    }, subtitle)), /*#__PURE__*/React.createElement("div", {
      style: {
        marginLeft: 'auto',
        display: 'flex',
        alignItems: 'center',
        gap: 8
      }
    }, right));
  }

  // Bottom tab bar — Record | Records
  function TabBar({
    tab,
    onTab
  }) {
    const tabs = [{
      id: 'record',
      icon: 'mic',
      label: 'Record'
    }, {
      id: 'records',
      icon: 'inbox',
      label: 'Records'
    }];
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        borderTop: '1px solid var(--border)',
        background: 'var(--surface)',
        paddingBottom: 18
      }
    }, tabs.map(t => {
      const active = tab === t.id;
      return /*#__PURE__*/React.createElement("button", {
        key: t.id,
        onClick: () => onTab(t.id),
        style: {
          flex: 1,
          background: 'transparent',
          border: 'none',
          cursor: 'pointer',
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          gap: 3,
          padding: '10px 0 4px',
          color: active ? 'var(--amber-600)' : 'var(--text-muted)'
        }
      }, /*#__PURE__*/React.createElement(Icon, {
        name: t.icon,
        size: 22,
        color: active ? 'var(--amber-600)' : 'var(--text-muted)'
      }), /*#__PURE__*/React.createElement("span", {
        style: {
          fontSize: 11,
          fontWeight: active ? 700 : 500
        }
      }, t.label));
    }));
  }

  // little "filled by Obli" marker
  function ObliMark({
    size = 16
  }) {
    return /*#__PURE__*/React.createElement("span", {
      title: "Filled by Obli",
      style: {
        width: size,
        height: size,
        borderRadius: '50%',
        background: 'var(--amber-500)',
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "check",
      size: size * 0.66,
      color: "var(--n-950)",
      strokeWidth: 3
    }));
  }

  // tappable select sheet
  function MiniSelect({
    value,
    placeholder,
    options,
    onChange,
    invalid
  }) {
    const [open, setOpen] = React.useState(false);
    return /*#__PURE__*/React.createElement("div", {
      style: {
        position: 'relative'
      }
    }, /*#__PURE__*/React.createElement("button", {
      onClick: () => setOpen(o => !o),
      style: {
        width: '100%',
        height: 44,
        padding: '0 12px',
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        background: 'var(--surface)',
        cursor: 'pointer',
        textAlign: 'left',
        border: `1px solid ${invalid ? 'var(--amber-500)' : 'var(--border-strong)'}`,
        borderRadius: 'var(--radius-md)',
        boxShadow: invalid ? 'var(--shadow-focus)' : 'none',
        fontFamily: 'var(--font-sans)',
        fontSize: 15,
        color: value ? 'var(--text)' : 'var(--text-muted)'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        flex: 1,
        minWidth: 0,
        whiteSpace: 'nowrap',
        overflow: 'hidden',
        textOverflow: 'ellipsis'
      }
    }, value || placeholder), /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'flex',
        color: 'var(--text-muted)',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "chevron-down",
      size: 18
    }))), open && /*#__PURE__*/React.createElement("div", {
      style: {
        position: 'absolute',
        top: 48,
        left: 0,
        right: 0,
        zIndex: 30,
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-md)',
        boxShadow: 'var(--shadow-lg)',
        overflow: 'hidden'
      }
    }, options.map(opt => /*#__PURE__*/React.createElement("button", {
      key: opt,
      onClick: () => {
        onChange(opt);
        setOpen(false);
      },
      style: {
        width: '100%',
        textAlign: 'left',
        padding: '11px 12px',
        background: 'transparent',
        border: 'none',
        borderBottom: '1px solid var(--border)',
        cursor: 'pointer',
        fontSize: 15,
        color: 'var(--text)',
        display: 'flex',
        alignItems: 'center',
        gap: 8
      }
    }, value === opt && /*#__PURE__*/React.createElement(Icon, {
      name: "check",
      size: 16,
      color: "var(--amber-600)"
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: value === opt ? 0 : 24
      }
    }, opt)))));
  }
  window.ObliApp = window.ObliApp || {};
  Object.assign(window.ObliApp, {
    AppHeader,
    TabBar,
    ObliMark,
    MiniSelect
  });
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/mobile/ui.jsx", error: String((e && e.message) || e) }); }

// ui_kits/web/DetailPanel.jsx
try { (() => {
// ui_kits/web/DetailPanel.jsx — RFI detail drawer
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Button,
    Badge,
    Tag,
    Avatar,
    Icon,
    Waveform
  } = O;
  const {
    ACTIVITY
  } = window.ObliWeb;
  function Meta({
    label,
    children
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        flexDirection: 'column',
        gap: 5
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-label"
    }, label), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 14,
        color: 'var(--text)'
      }
    }, children));
  }
  function DetailPanel({
    row,
    onClose
  }) {
    const [playing, setPlaying] = React.useState(false);
    if (!row) return null;
    return /*#__PURE__*/React.createElement("div", {
      style: {
        width: 400,
        flexShrink: 0,
        borderLeft: '1px solid var(--border)',
        background: 'var(--surface)',
        display: 'flex',
        flexDirection: 'column',
        height: '100%'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '18px 22px 16px',
        borderBottom: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        marginBottom: 12
      }
    }, /*#__PURE__*/React.createElement(Badge, {
      tone: row.tone,
      dot: true
    }, row.status), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 12.5,
        fontWeight: 600,
        color: 'var(--text-secondary)'
      }
    }, row.id), /*#__PURE__*/React.createElement("button", {
      onClick: onClose,
      className: "obli-iconbtn",
      style: {
        marginLeft: 'auto',
        width: 32,
        height: 32,
        border: 'none',
        background: 'transparent',
        borderRadius: 'var(--radius-md)',
        cursor: 'pointer',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        color: 'var(--text-muted)'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "x",
      size: 18
    }))), /*#__PURE__*/React.createElement("h2", {
      style: {
        fontSize: 18,
        fontWeight: 700,
        letterSpacing: '-0.02em',
        lineHeight: 1.3
      }
    }, row.subject)), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        overflow: 'auto',
        padding: '18px 22px 22px',
        display: 'flex',
        flexDirection: 'column',
        gap: 20
      }
    }, row.voice && /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: '12px 14px',
        background: 'var(--surface-2)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-lg)'
      }
    }, /*#__PURE__*/React.createElement("button", {
      onClick: () => setPlaying(p => !p),
      style: {
        width: 38,
        height: 38,
        borderRadius: '50%',
        border: 'none',
        background: 'var(--green-500)',
        color: '#fff',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        cursor: 'pointer',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: playing ? 'pause' : 'play',
      size: 16
    })), /*#__PURE__*/React.createElement(Waveform, {
      live: playing,
      bars: 26,
      seed: 4,
      color: "var(--amber-500)",
      height: 28,
      barWidth: 3,
      gap: 3
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        marginLeft: 'auto',
        fontSize: 12,
        color: 'var(--text-muted)'
      }
    }, "0:37")), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'grid',
        gridTemplateColumns: '1fr 1fr',
        gap: 18
      }
    }, /*#__PURE__*/React.createElement(Meta, {
      label: "Location"
    }, /*#__PURE__*/React.createElement(Tag, {
      icon: /*#__PURE__*/React.createElement(Icon, {
        name: "map-pin",
        size: 12
      })
    }, row.loc)), /*#__PURE__*/React.createElement(Meta, {
      label: "Spec section"
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono"
    }, row.spec)), /*#__PURE__*/React.createElement(Meta, {
      label: "Assignee"
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'inline-flex',
        alignItems: 'center',
        gap: 8
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: row.assignee,
      size: 22
    }), row.assignee)), /*#__PURE__*/React.createElement(Meta, {
      label: "Created by"
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'inline-flex',
        alignItems: 'center',
        gap: 8
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: row.who,
      size: 22
    }), row.who)), /*#__PURE__*/React.createElement(Meta, {
      label: "Priority"
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        fontWeight: 600
      }
    }, row.priority)), /*#__PURE__*/React.createElement(Meta, {
      label: "Due"
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono"
    }, row.due))), /*#__PURE__*/React.createElement("div", null, /*#__PURE__*/React.createElement("span", {
      className: "obli-label",
      style: {
        display: 'block',
        marginBottom: 8
      }
    }, "Question"), /*#__PURE__*/React.createElement("p", {
      style: {
        fontSize: 14,
        lineHeight: 1.55,
        color: 'var(--text-secondary)'
      }
    }, "The #5 bars from the shear wall conflict with the stair stringer connection at the north stair landing. Please confirm the revised rebar layout before the scheduled pour.")), /*#__PURE__*/React.createElement("div", null, /*#__PURE__*/React.createElement("span", {
      className: "obli-label",
      style: {
        display: 'block',
        marginBottom: 12
      }
    }, "Activity"), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        flexDirection: 'column',
        gap: 14
      }
    }, ACTIVITY.map((a, i) => /*#__PURE__*/React.createElement("div", {
      key: i,
      style: {
        display: 'flex',
        gap: 10
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        width: 7,
        height: 7,
        borderRadius: '50%',
        marginTop: 6,
        flexShrink: 0,
        background: a.tone === 'amber' ? 'var(--amber-500)' : a.tone === 'synced' ? 'var(--blue-500)' : 'var(--n-300)'
      }
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 13,
        lineHeight: 1.4
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        fontWeight: 600,
        color: 'var(--text)'
      }
    }, a.who), /*#__PURE__*/React.createElement("span", {
      style: {
        color: 'var(--text-secondary)'
      }
    }, " ", a.act), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: 'var(--text-muted)',
        marginTop: 2
      }
    }, a.time))))))), /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '14px 22px',
        borderTop: '1px solid var(--border)',
        display: 'flex',
        gap: 10
      }
    }, /*#__PURE__*/React.createElement(Button, {
      variant: "secondary",
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "link",
        size: 16
      })
    }, "Open in Procore"), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1
      }
    }, /*#__PURE__*/React.createElement(Button, {
      variant: "primary",
      block: true,
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "send",
        size: 16
      })
    }, "Reply"))));
  }
  window.ObliWeb = window.ObliWeb || {};
  window.ObliWeb.DetailPanel = DetailPanel;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/web/DetailPanel.jsx", error: String((e && e.message) || e) }); }

// ui_kits/web/RfiTable.jsx
try { (() => {
// ui_kits/web/RfiTable.jsx — main RFI log view
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Button,
    Badge,
    Avatar,
    Icon,
    Input
  } = O;
  function Stat({
    label,
    value,
    tone
  }) {
    const colors = {
      open: 'var(--red-500)',
      pending: 'var(--yellow-500)',
      answered: 'var(--green-500)',
      synced: 'var(--blue-500)'
    };
    return /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        padding: '14px 16px',
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-lg)',
        display: 'flex',
        flexDirection: 'column',
        gap: 6
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 7
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 8,
        height: 8,
        borderRadius: '50%',
        background: colors[tone]
      }
    }), /*#__PURE__*/React.createElement("span", {
      className: "obli-label"
    }, label)), /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 30,
        fontWeight: 800,
        letterSpacing: '-0.03em',
        lineHeight: 1
      }
    }, value));
  }
  function FilterTab({
    label,
    count,
    active,
    onClick
  }) {
    return /*#__PURE__*/React.createElement("button", {
      onClick: onClick,
      className: "obli-tab",
      style: {
        background: 'transparent',
        border: 'none',
        cursor: 'pointer',
        padding: '8px 2px',
        display: 'flex',
        alignItems: 'center',
        gap: 7,
        fontSize: 14,
        fontWeight: 600,
        color: active ? 'var(--text)' : 'var(--text-muted)',
        borderBottom: active ? '2px solid var(--amber-500)' : '2px solid transparent',
        marginBottom: -1
      }
    }, label, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 11,
        color: active ? 'var(--amber-700)' : 'var(--text-muted)',
        background: active ? 'var(--amber-50)' : 'var(--surface-2)',
        padding: '1px 7px',
        borderRadius: 999
      }
    }, count));
  }
  function Row({
    r,
    selected,
    onClick
  }) {
    const prColors = {
      High: 'var(--red-500)',
      Med: 'var(--yellow-600)',
      Low: 'var(--n-400)'
    };
    return /*#__PURE__*/React.createElement("tr", {
      onClick: onClick,
      style: {
        cursor: 'pointer',
        background: selected ? 'var(--amber-50)' : 'transparent',
        borderBottom: '1px solid var(--border)'
      }
    }, /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 14px'
      }
    }, /*#__PURE__*/React.createElement(Badge, {
      tone: r.tone,
      dot: true
    }, r.status)), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 10px'
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 12.5,
        fontWeight: 600,
        color: 'var(--text-secondary)',
        whiteSpace: 'nowrap'
      }
    }, r.id)), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 10px',
        maxWidth: 320
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 8
      }
    }, r.voice && /*#__PURE__*/React.createElement(Icon, {
      name: "mic",
      size: 14,
      color: "var(--amber-600)"
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 14,
        fontWeight: 500,
        color: 'var(--text)',
        overflow: 'hidden',
        textOverflow: 'ellipsis',
        whiteSpace: 'nowrap'
      }
    }, r.subject))), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 10px'
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 12,
        color: 'var(--text-secondary)',
        whiteSpace: 'nowrap'
      }
    }, r.loc)), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 10px'
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 12,
        color: 'var(--text-secondary)',
        whiteSpace: 'nowrap'
      }
    }, r.spec)), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 10px'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'inline-flex',
        alignItems: 'center',
        gap: 7,
        whiteSpace: 'nowrap'
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: r.assignee,
      size: 24
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 13,
        color: 'var(--text-secondary)'
      }
    }, r.assignee))), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 10px'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        display: 'inline-flex',
        alignItems: 'center',
        gap: 6,
        fontSize: 12.5,
        fontWeight: 600,
        color: prColors[r.priority]
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 6,
        height: 6,
        borderRadius: '50%',
        background: prColors[r.priority]
      }
    }), r.priority)), /*#__PURE__*/React.createElement("td", {
      style: {
        padding: '13px 14px 13px 10px',
        textAlign: 'right'
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        fontSize: 12,
        color: 'var(--text-muted)'
      }
    }, r.due)));
  }
  function RfiTable({
    rows,
    selectedId,
    onSelect
  }) {
    const [tab, setTab] = React.useState('All');
    const counts = {
      All: rows.length,
      Open: rows.filter(r => r.tone === 'open').length,
      Pending: rows.filter(r => r.tone === 'pending').length,
      Closed: rows.filter(r => r.tone === 'answered').length
    };
    const filtered = tab === 'All' ? rows : tab === 'Open' ? rows.filter(r => r.tone === 'open') : tab === 'Pending' ? rows.filter(r => r.tone === 'pending') : rows.filter(r => r.tone === 'answered');
    const Th = ({
      children,
      style
    }) => /*#__PURE__*/React.createElement("th", {
      style: {
        textAlign: 'left',
        padding: '0 10px 10px',
        position: 'sticky',
        top: 0,
        background: 'var(--bg)',
        ...style
      }
    }, /*#__PURE__*/React.createElement("span", {
      className: "obli-label"
    }, children));
    return /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        display: 'flex',
        flexDirection: 'column',
        minWidth: 0,
        height: '100%'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '18px 28px 0',
        display: 'flex',
        alignItems: 'center',
        gap: 16
      }
    }, /*#__PURE__*/React.createElement("div", null, /*#__PURE__*/React.createElement("h1", {
      style: {
        fontSize: 24,
        fontWeight: 800,
        letterSpacing: '-0.025em'
      }
    }, "RFIs"), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 12,
        color: 'var(--text-muted)',
        marginTop: 2
      }
    }, "Mercer Tower \xB7 9 active")), /*#__PURE__*/React.createElement("div", {
      style: {
        marginLeft: 'auto',
        width: 280
      }
    }, /*#__PURE__*/React.createElement(Input, {
      placeholder: "Search RFIs, specs, grids\u2026",
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "search",
        size: 16
      }),
      size: "sm"
    })), /*#__PURE__*/React.createElement(Button, {
      variant: "dark",
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "sync",
        size: 16
      })
    }, "Sync"), /*#__PURE__*/React.createElement(Button, {
      variant: "primary",
      iconLeft: /*#__PURE__*/React.createElement(Icon, {
        name: "mic",
        size: 16
      })
    }, "New from voice")), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        gap: 12,
        padding: '18px 28px 0'
      }
    }, /*#__PURE__*/React.createElement(Stat, {
      label: "Open",
      value: "3",
      tone: "open"
    }), /*#__PURE__*/React.createElement(Stat, {
      label: "In review",
      value: "2",
      tone: "pending"
    }), /*#__PURE__*/React.createElement(Stat, {
      label: "Closed (wk)",
      value: "2",
      tone: "answered"
    }), /*#__PURE__*/React.createElement(Stat, {
      label: "Synced",
      value: "9/9",
      tone: "synced"
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        gap: 22,
        padding: '16px 28px 0',
        borderBottom: '1px solid var(--border)'
      }
    }, ['All', 'Open', 'Pending', 'Closed'].map(t => /*#__PURE__*/React.createElement(FilterTab, {
      key: t,
      label: t,
      count: counts[t],
      active: tab === t,
      onClick: () => setTab(t)
    }))), /*#__PURE__*/React.createElement("div", {
      style: {
        flex: 1,
        overflow: 'auto',
        padding: '0 28px 28px'
      }
    }, /*#__PURE__*/React.createElement("table", {
      style: {
        width: '100%',
        borderCollapse: 'collapse',
        marginTop: 6
      }
    }, /*#__PURE__*/React.createElement("thead", null, /*#__PURE__*/React.createElement("tr", null, /*#__PURE__*/React.createElement(Th, {
      style: {
        paddingLeft: 14
      }
    }, "Status"), /*#__PURE__*/React.createElement(Th, null, "RFI"), /*#__PURE__*/React.createElement(Th, null, "Subject"), /*#__PURE__*/React.createElement(Th, null, "Grid"), /*#__PURE__*/React.createElement(Th, null, "Spec"), /*#__PURE__*/React.createElement(Th, null, "Assignee"), /*#__PURE__*/React.createElement(Th, null, "Priority"), /*#__PURE__*/React.createElement(Th, {
      style: {
        textAlign: 'right',
        paddingRight: 14
      }
    }, "Due"))), /*#__PURE__*/React.createElement("tbody", null, filtered.map(r => /*#__PURE__*/React.createElement(Row, {
      key: r.id,
      r: r,
      selected: selectedId === r.id,
      onClick: () => onSelect(r)
    }))))));
  }
  window.ObliWeb = window.ObliWeb || {};
  window.ObliWeb.RfiTable = RfiTable;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/web/RfiTable.jsx", error: String((e && e.message) || e) }); }

// ui_kits/web/Sidebar.jsx
try { (() => {
// ui_kits/web/Sidebar.jsx — Obli web dashboard left nav (light)
(function () {
  const O = window.ObliDesignSystem_053ff0;
  const {
    Icon,
    Avatar
  } = O;
  function NavItem({
    icon,
    label,
    active,
    badge
  }) {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 11,
        padding: '9px 12px',
        borderRadius: 'var(--radius-md)',
        cursor: 'pointer',
        color: active ? 'var(--text)' : 'var(--text-secondary)',
        background: active ? 'var(--amber-50)' : 'transparent',
        fontWeight: active ? 600 : 500,
        fontSize: 14,
        boxShadow: active ? 'inset 2px 0 0 var(--amber-500)' : 'none'
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: icon,
      size: 18,
      color: active ? 'var(--amber-600)' : 'var(--text-muted)'
    }), label, badge != null && /*#__PURE__*/React.createElement("span", {
      className: "obli-mono",
      style: {
        marginLeft: 'auto',
        fontSize: 11,
        fontWeight: 600,
        color: active ? 'var(--amber-700)' : 'var(--text-secondary)',
        background: active ? 'var(--amber-100)' : 'var(--surface-2)',
        padding: '1px 7px',
        borderRadius: 999
      }
    }, badge));
  }
  function Sidebar() {
    return /*#__PURE__*/React.createElement("div", {
      style: {
        width: 240,
        flexShrink: 0,
        background: 'var(--surface)',
        borderRight: '1px solid var(--border)',
        display: 'flex',
        flexDirection: 'column',
        height: '100%'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '18px 18px 14px',
        display: 'flex',
        alignItems: 'center',
        gap: 11
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 30,
        height: 30,
        borderRadius: 8,
        background: 'var(--n-950)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center'
      }
    }, /*#__PURE__*/React.createElement("img", {
      src: "../../assets/obli-mark.png",
      alt: "Obli",
      style: {
        width: 20,
        height: 20
      }
    })), /*#__PURE__*/React.createElement("span", {
      style: {
        fontWeight: 800,
        fontSize: 19,
        letterSpacing: '-0.03em',
        color: 'var(--text)'
      }
    }, "obli"), /*#__PURE__*/React.createElement(Icon, {
      name: "chevron-down",
      size: 16,
      color: "var(--text-muted)",
      style: {
        marginLeft: 'auto'
      }
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        margin: '0 12px 14px',
        padding: '10px 12px',
        borderRadius: 'var(--radius-md)',
        background: 'var(--surface-2)',
        border: '1px solid var(--border)',
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        cursor: 'pointer'
      }
    }, /*#__PURE__*/React.createElement("span", {
      style: {
        width: 30,
        height: 30,
        borderRadius: 'var(--radius-sm)',
        background: 'var(--amber-500)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flexShrink: 0
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "building",
      size: 16,
      color: "var(--n-950)"
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        lineHeight: 1.2,
        overflow: 'hidden'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 13,
        fontWeight: 600,
        color: 'var(--text)',
        whiteSpace: 'nowrap'
      }
    }, "Mercer Tower"), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 10.5,
        color: 'var(--text-muted)'
      }
    }, "Procore \xB7 linked"))), /*#__PURE__*/React.createElement("div", {
      style: {
        padding: '0 12px',
        display: 'flex',
        flexDirection: 'column',
        gap: 2
      }
    }, /*#__PURE__*/React.createElement(NavItem, {
      icon: "mic",
      label: "Field log"
    }), /*#__PURE__*/React.createElement(NavItem, {
      icon: "file-text",
      label: "RFIs",
      active: true,
      badge: "3"
    }), /*#__PURE__*/React.createElement(NavItem, {
      icon: "inbox",
      label: "Submittals",
      badge: "7"
    }), /*#__PURE__*/React.createElement(NavItem, {
      icon: "layout-grid",
      label: "Drawings"
    }), /*#__PURE__*/React.createElement(NavItem, {
      icon: "user",
      label: "Team"
    })), /*#__PURE__*/React.createElement("div", {
      style: {
        marginTop: 'auto',
        padding: 12,
        display: 'flex',
        flexDirection: 'column',
        gap: 2
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        margin: '0 0 8px',
        padding: '11px 12px',
        borderRadius: 'var(--radius-md)',
        background: 'var(--info-bg)',
        border: '1px solid var(--blue-100)'
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 7,
        marginBottom: 4
      }
    }, /*#__PURE__*/React.createElement(Icon, {
      name: "sync",
      size: 14,
      color: "var(--blue-600)"
    }), /*#__PURE__*/React.createElement("span", {
      style: {
        fontSize: 12,
        fontWeight: 600,
        color: 'var(--blue-700)'
      }
    }, "Procore sync"), /*#__PURE__*/React.createElement("span", {
      style: {
        marginLeft: 'auto',
        width: 7,
        height: 7,
        borderRadius: '50%',
        background: 'var(--green-500)'
      }
    })), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 10.5,
        color: 'var(--blue-600)'
      }
    }, "Up to date \xB7 2m ago")), /*#__PURE__*/React.createElement(NavItem, {
      icon: "settings",
      label: "Settings"
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '8px 12px'
      }
    }, /*#__PURE__*/React.createElement(Avatar, {
      name: "Sam Carter",
      size: 30
    }), /*#__PURE__*/React.createElement("div", {
      style: {
        lineHeight: 1.2
      }
    }, /*#__PURE__*/React.createElement("div", {
      style: {
        fontSize: 13,
        fontWeight: 600,
        color: 'var(--text)'
      }
    }, "Sam Carter"), /*#__PURE__*/React.createElement("div", {
      className: "obli-mono",
      style: {
        fontSize: 10.5,
        color: 'var(--text-muted)'
      }
    }, "Superintendent")))));
  }
  window.ObliWeb = window.ObliWeb || {};
  window.ObliWeb.Sidebar = Sidebar;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/web/Sidebar.jsx", error: String((e && e.message) || e) }); }

// ui_kits/web/WebApp.jsx
try { (() => {
// ui_kits/web/App.jsx — Obli web dashboard shell
(function () {
  const {
    Sidebar,
    RfiTable,
    DetailPanel,
    WEB_ROWS
  } = window.ObliWeb;
  function WebApp() {
    const [selected, setSelected] = React.useState(WEB_ROWS[0]);
    return /*#__PURE__*/React.createElement("div", {
      style: {
        display: 'flex',
        height: '100%',
        width: '100%',
        background: 'var(--bg)',
        fontFamily: 'var(--font-sans)'
      }
    }, /*#__PURE__*/React.createElement(Sidebar, null), /*#__PURE__*/React.createElement(RfiTable, {
      rows: WEB_ROWS,
      selectedId: selected ? selected.id : null,
      onSelect: setSelected
    }), /*#__PURE__*/React.createElement(DetailPanel, {
      row: selected,
      onClose: () => setSelected(null)
    }));
  }
  window.ObliWeb.App = WebApp;
})();
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/web/WebApp.jsx", error: String((e && e.message) || e) }); }

// ui_kits/web/data.jsx
try { (() => {
// ui_kits/web/data.jsx — Obli web dashboard seed data
const WEB_ROWS = [{
  id: 'RFI-0429',
  tone: 'synced',
  status: 'Procore',
  subject: 'Rebar conflict at north stair landing — grid C4',
  loc: 'C4 / L2',
  spec: '03 30 00',
  assignee: 'Elena Voss',
  who: 'You',
  age: 'Just now',
  due: 'Thu',
  voice: true,
  priority: 'High'
}, {
  id: 'RFI-0428',
  tone: 'open',
  status: 'Open',
  subject: 'Rebar conflict at north stair landing',
  loc: 'C4 / L2',
  spec: '03 30 00',
  assignee: 'Elena Voss',
  who: 'Marcus Reyes',
  age: '8m',
  due: '2d',
  voice: true,
  priority: 'High'
}, {
  id: 'RFI-0427',
  tone: 'pending',
  status: 'In review',
  subject: 'Door 2-114 swing clashes with electrical panel',
  loc: 'B2 / L2',
  spec: '08 11 00',
  assignee: 'Tom Hale',
  who: 'Dana Liu',
  age: '1h',
  due: '3d',
  voice: true,
  priority: 'Med'
}, {
  id: 'RFI-0426',
  tone: 'open',
  status: 'Open',
  subject: 'Missing dim. for canopy steel embed plates',
  loc: 'A3 / Roof',
  spec: '05 12 00',
  assignee: 'Elena Voss',
  who: 'Pat Owens',
  age: '3h',
  due: 'Today',
  voice: false,
  priority: 'High'
}, {
  id: 'RFI-0425',
  tone: 'synced',
  status: 'Procore',
  subject: 'Confirm slab edge elevation at curtain wall',
  loc: 'A1 / L3',
  spec: '03 30 00',
  assignee: 'Tom Hale',
  who: 'Pat Owens',
  age: '1d',
  due: '4d',
  voice: false,
  priority: 'Med'
}, {
  id: 'RFI-0424',
  tone: 'answered',
  status: 'Closed',
  subject: 'Fire-rated assembly at mech room partition',
  loc: 'D1 / L1',
  spec: '09 21 00',
  assignee: 'Tom Hale',
  who: 'Marcus Reyes',
  age: '1d',
  due: '—',
  voice: true,
  priority: 'Low'
}, {
  id: 'RFI-0421',
  tone: 'answered',
  status: 'Closed',
  subject: 'Sleeve sizes for mechanical risers',
  loc: 'Riser 3',
  spec: '23 05 00',
  assignee: 'Elena Voss',
  who: 'Marcus Reyes',
  age: '2d',
  due: '—',
  voice: true,
  priority: 'Med'
}, {
  id: 'RFI-0419',
  tone: 'pending',
  status: 'In review',
  subject: 'Waterproofing detail at planter / slab junction',
  loc: 'C2 / Plaza',
  spec: '07 14 00',
  assignee: 'Tom Hale',
  who: 'Dana Liu',
  age: '3d',
  due: '1d',
  voice: false,
  priority: 'Med'
}];
const ACTIVITY = [{
  who: 'You',
  act: 'created this RFI from a voice note',
  time: 'Just now',
  tone: 'amber'
}, {
  who: 'Obli',
  act: 'detected spec 03 30 00 and grid C4 automatically',
  time: 'Just now',
  tone: 'neutral'
}, {
  who: 'System',
  act: 'synced to Procore project Mercer Tower',
  time: 'Just now',
  tone: 'synced'
}];
window.ObliWeb = window.ObliWeb || {};
Object.assign(window.ObliWeb, {
  WEB_ROWS,
  ACTIVITY
});
})(); } catch (e) { __ds_ns.__errors.push({ path: "ui_kits/web/data.jsx", error: String((e && e.message) || e) }); }

__ds_ns.Avatar = __ds_scope.Avatar;

__ds_ns.Badge = __ds_scope.Badge;

__ds_ns.Button = __ds_scope.Button;

__ds_ns.Card = __ds_scope.Card;

__ds_ns.IconButton = __ds_scope.IconButton;

__ds_ns.Input = __ds_scope.Input;

__ds_ns.Switch = __ds_scope.Switch;

__ds_ns.Tag = __ds_scope.Tag;

__ds_ns.Icon = __ds_scope.Icon;

__ds_ns.ICON_NAMES = __ds_scope.ICON_NAMES;

__ds_ns.VoiceButton = __ds_scope.VoiceButton;

__ds_ns.Waveform = __ds_scope.Waveform;

})();
