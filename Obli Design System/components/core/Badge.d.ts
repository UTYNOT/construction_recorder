import * as React from 'react';

export interface BadgeProps {
  children?: React.ReactNode;
  /** Workflow tone. @default 'neutral' */
  tone?: 'neutral' | 'open' | 'pending' | 'answered' | 'synced' | 'amber';
  /** Leading status dot. @default false */
  dot?: boolean;
  size?: 'sm' | 'md';
  style?: React.CSSProperties;
}

/** Status pill for RFI/task workflow states — open, pending, answered, synced. Mono uppercase label. */
export function Badge(props: BadgeProps): JSX.Element;
