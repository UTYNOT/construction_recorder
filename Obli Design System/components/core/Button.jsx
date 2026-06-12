import React from 'react';

/**
 * Obli Button — sturdy, field-ready. Amber primary with near-black label.
 */
export function Button({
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
    sm: { height: 32, padding: '0 12px', font: 'var(--text-sm)', gap: 6 },
    md: { height: 40, padding: '0 16px', font: 'var(--text-sm)', gap: 8 },
    lg: { height: 48, padding: '0 22px', font: 'var(--text-md)', gap: 8 },
  };
  const s = sizes[size] || sizes.md;

  const variants = {
    primary: {
      background: 'var(--primary)',
      color: 'var(--on-primary)',
      border: '1px solid transparent',
    },
    secondary: {
      background: 'var(--surface)',
      color: 'var(--text)',
      border: '1px solid var(--border-strong)',
    },
    ghost: {
      background: 'transparent',
      color: 'var(--text)',
      border: '1px solid transparent',
    },
    danger: {
      background: 'var(--danger)',
      color: '#fff',
      border: '1px solid transparent',
    },
    dark: {
      background: 'var(--n-900)',
      color: 'var(--n-25)',
      border: '1px solid transparent',
    },
  };
  const v = variants[variant] || variants.primary;

  return (
    <button
      type={type}
      disabled={disabled}
      className={`obli-btn obli-btn--${variant}`}
      style={{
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
        ...style,
      }}
      {...rest}
    >
      {iconLeft && <span style={{ display: 'flex', flexShrink: 0 }}>{iconLeft}</span>}
      {children && <span>{children}</span>}
      {iconRight && <span style={{ display: 'flex', flexShrink: 0 }}>{iconRight}</span>}
    </button>
  );
}
