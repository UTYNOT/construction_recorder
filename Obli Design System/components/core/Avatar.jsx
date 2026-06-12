import React from 'react';

/**
 * Avatar — initials or image. Trade-team member identity.
 */
export function Avatar({ name = '', src = null, size = 36, style = {}, ...rest }) {
  const initials = name
    .split(' ')
    .map((p) => p[0])
    .filter(Boolean)
    .slice(0, 2)
    .join('')
    .toUpperCase();
  // deterministic warm tint from name
  const palette = ['var(--amber-500)', 'var(--blue-500)', 'var(--green-500)', 'var(--red-500)', 'var(--n-700)'];
  const idx = name ? name.charCodeAt(0) % palette.length : 0;
  return (
    <div
      style={{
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
        ...style,
      }}
      {...rest}
    >
      {src ? (
        <img src={src} alt={name} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
      ) : (
        initials
      )}
    </div>
  );
}
