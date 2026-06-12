import React from 'react';

/**
 * Status badge / pill. Workflow states + neutral. Mono label, dot optional.
 */
export function Badge({
  children,
  tone = 'neutral',
  dot = false,
  size = 'md',
  style = {},
  ...rest
}) {
  const tones = {
    neutral: { bg: 'var(--surface-2)', fg: 'var(--text-secondary)', dotc: 'var(--n-400)' },
    open:    { bg: 'var(--danger-bg)', fg: 'var(--red-700)', dotc: 'var(--red-500)' },
    pending: { bg: 'var(--warning-bg)', fg: 'var(--yellow-600)', dotc: 'var(--yellow-500)' },
    answered:{ bg: 'var(--success-bg)', fg: 'var(--green-700)', dotc: 'var(--green-500)' },
    synced:  { bg: 'var(--info-bg)', fg: 'var(--blue-700)', dotc: 'var(--blue-500)' },
    amber:   { bg: 'var(--amber-50)', fg: 'var(--amber-700)', dotc: 'var(--amber-500)' },
  };
  const t = tones[tone] || tones.neutral;
  const sz = size === 'sm'
    ? { pad: '2px 8px', fs: 'var(--text-2xs)' }
    : { pad: '3px 10px', fs: 'var(--text-xs)' };
  return (
    <span
      style={{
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
        ...style,
      }}
      {...rest}
    >
      {dot && (
        <span style={{ width: 6, height: 6, borderRadius: '50%', background: t.dotc, flexShrink: 0 }} />
      )}
      {children}
    </span>
  );
}
