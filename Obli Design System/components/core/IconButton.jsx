import React from 'react';

/**
 * Square icon-only button. For toolbars, list rows, composer actions.
 */
export function IconButton({
  children,
  size = 'md',
  variant = 'ghost',
  disabled = false,
  label,
  style = {},
  ...rest
}) {
  const dims = { sm: 32, md: 40, lg: 48 };
  const d = dims[size] || dims.md;
  const variants = {
    ghost: { background: 'transparent', color: 'var(--text-secondary)', border: '1px solid transparent' },
    outline: { background: 'var(--surface)', color: 'var(--text)', border: '1px solid var(--border-strong)' },
    solid: { background: 'var(--n-900)', color: 'var(--n-25)', border: '1px solid transparent' },
  };
  const v = variants[variant] || variants.ghost;
  return (
    <button
      type="button"
      aria-label={label}
      disabled={disabled}
      className="obli-iconbtn"
      style={{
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
        ...style,
      }}
      {...rest}
    >
      {children}
    </button>
  );
}
