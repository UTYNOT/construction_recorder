import * as React from 'react';

export interface IconButtonProps {
  children?: React.ReactNode;
  size?: 'sm' | 'md' | 'lg';
  variant?: 'ghost' | 'outline' | 'solid';
  disabled?: boolean;
  /** Accessible label (aria-label). */
  label?: string;
  style?: React.CSSProperties;
  onClick?: (e: React.MouseEvent<HTMLButtonElement>) => void;
}

/** Square icon-only button for toolbars, list rows and composer actions. */
export function IconButton(props: IconButtonProps): JSX.Element;
