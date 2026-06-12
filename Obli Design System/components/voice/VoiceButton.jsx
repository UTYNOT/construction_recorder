import React from 'react';

/**
 * VoiceButton — Obli's signature capture control. Green "ready" mic that
 * becomes a red pulsing stop while recording. The product's primary affordance.
 */
export function VoiceButton({ recording = false, size = 72, onClick, label, style = {}, ...rest }) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={label || (recording ? 'Stop recording' : 'Start voice note')}
      aria-pressed={recording}
      className="obli-voicebtn"
      style={{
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
        boxShadow: recording
          ? '0 0 0 0 color-mix(in srgb, var(--red-500) 50%, transparent)'
          : '0 6px 20px color-mix(in srgb, var(--green-500) 42%, transparent)',
        animation: recording ? 'obli-pulse 1.4s var(--ease-out) infinite' : 'none',
        transition: 'background var(--dur-base) var(--ease-out), transform var(--dur-fast) var(--ease-out)',
        ...style,
      }}
      {...rest}
    >
      {recording ? (
        <span style={{ width: size * 0.3, height: size * 0.3, borderRadius: 4, background: '#fff' }} />
      ) : (
        <svg width={size * 0.42} height={size * 0.42} viewBox="0 0 24 24" fill="none"
          stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
          <rect x="9" y="2" width="6" height="12" rx="3" fill="currentColor" stroke="none" />
          <path d="M5 11a7 7 0 0 0 14 0" />
          <path d="M12 18v3" />
        </svg>
      )}
    </button>
  );
}
