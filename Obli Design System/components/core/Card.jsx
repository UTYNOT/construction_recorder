import React from 'react';

/**
 * Surface container. Optional interactive (hover lift) and accent bar.
 */
export function Card({
  children,
  interactive = false,
  padding = 'md',
  accent = null,
  style = {},
  ...rest
}) {
  const pads = { none: 0, sm: 'var(--space-3)', md: 'var(--space-4)', lg: 'var(--space-6)' };
  return (
    <div
      className={interactive ? 'obli-card obli-card--interactive' : 'obli-card'}
      style={{
        background: 'var(--surface)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius-lg)',
        padding: pads[padding] ?? pads.md,
        boxShadow: 'var(--shadow-sm)',
        borderLeft: accent ? `3px solid ${accent}` : undefined,
        transition: 'box-shadow var(--dur-base) var(--ease-out), transform var(--dur-base) var(--ease-out)',
        cursor: interactive ? 'pointer' : 'default',
        ...style,
      }}
      {...rest}
    >
      {children}
    </div>
  );
}
