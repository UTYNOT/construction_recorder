import * as React from 'react';

export interface SwitchProps {
  checked?: boolean;
  onChange?: (next: boolean) => void;
  disabled?: boolean;
  label?: string;
  style?: React.CSSProperties;
}

/** Binary toggle. Amber track when on; optional trailing label. */
export function Switch(props: SwitchProps): JSX.Element;
