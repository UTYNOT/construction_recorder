import * as React from 'react';

export interface VoiceButtonProps {
  /** Toggles to the red pulsing stop state. @default false */
  recording?: boolean;
  /** Pixel diameter. @default 72 */
  size?: number;
  onClick?: (e: React.MouseEvent<HTMLButtonElement>) => void;
  label?: string;
  style?: React.CSSProperties;
}

/**
 * Obli's signature voice-capture control — green "ready" mic that becomes a red pulsing stop while recording.
 * @startingPoint section="Voice" subtitle="The signature capture mic" viewport="700x260"
 */
export function VoiceButton(props: VoiceButtonProps): JSX.Element;
