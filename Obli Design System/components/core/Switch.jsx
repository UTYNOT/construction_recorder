import React from 'react';

/**
 * Switch — binary toggle. Amber when on.
 */
export function Switch({ checked = false, onChange, disabled = false, label, style = {}, ...rest }) {
  const toggle = () => { if (!disabled && onChange) onChange(!checked); };
  const control = (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      disabled={disabled}
      onClick={toggle}
      style={{
        width: 42, height: 24, borderRadius: 'var(--radius-pill)',
        background: checked ? 'var(--primary)' : 'var(--n-300)',
        border: 'none', padding: 2, cursor: disabled ? 'not-allowed' : 'pointer',
        opacity: disabled ? 0.5 : 1, display: 'inline-flex', alignItems: 'center',
        transition: 'background var(--dur-base) var(--ease-out)', flexShrink: 0, ...style,
      }}
      {...rest}
    >
      <span style={{
        width: 20, height: 20, borderRadius: '50%', background: 'var(--n-0)',
        boxShadow: 'var(--shadow-sm)',
        transform: checked ? 'translateX(18px)' : 'translateX(0)',
        transition: 'transform var(--dur-base) var(--ease-out)',
      }} />
    </button>
  );
  if (!label) return control;
  return (
    <label style={{ display: 'inline-flex', alignItems: 'center', gap: 10, cursor: disabled ? 'not-allowed' : 'pointer' }}>
      {control}
      <span style={{ fontSize: 'var(--text-sm)', color: 'var(--text)' }}>{label}</span>
    </label>
  );
}
