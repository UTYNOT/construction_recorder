import React from 'react';

/**
 * Waveform — audio capture visualization. Animated bars while live,
 * static seeded bars for a recorded clip.
 */
export function Waveform({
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
  const heights = Array.from({ length: bars }, (_, i) => {
    const n = Math.sin((i + 1) * seed * 0.7) * 0.5 + 0.5;
    return 0.25 + n * 0.75;
  });
  return (
    <div
      style={{ display: 'flex', alignItems: 'center', gap, height, ...style }}
      {...rest}
    >
      {heights.map((h, i) => (
        <span
          key={i}
          style={{
            display: 'block',
            width: barWidth,
            height: `${Math.round(h * height)}px`,
            borderRadius: 'var(--radius-pill)',
            background: color,
            transformOrigin: 'center',
            animation: live ? `obli-wave ${0.7 + (i % 5) * 0.12}s var(--ease-standard) ${i * 0.04}s infinite` : 'none',
          }}
        />
      ))}
    </div>
  );
}
