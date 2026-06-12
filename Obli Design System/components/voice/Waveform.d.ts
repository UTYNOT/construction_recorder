import * as React from 'react';

export interface WaveformProps {
  /** Number of bars. @default 28 */
  bars?: number;
  /** Animate bars (live capture). @default false */
  live?: boolean;
  color?: string;
  height?: number;
  barWidth?: number;
  gap?: number;
  seed?: number;
  style?: React.CSSProperties;
}

/** Audio waveform visualization — animated while live, static seeded bars for a recorded clip. */
export function Waveform(props: WaveformProps): JSX.Element;
