import * as React from 'react';

export interface CardProps {
  children?: React.ReactNode;
  /** Hover lift + pointer. @default false */
  interactive?: boolean;
  padding?: 'none' | 'sm' | 'md' | 'lg';
  /** CSS color for a 3px left accent bar (e.g. status color). */
  accent?: string;
  style?: React.CSSProperties;
  onClick?: (e: React.MouseEvent<HTMLDivElement>) => void;
}

/** Surface container with subtle border + warm shadow. Optional interactive lift and status accent bar. */
export function Card(props: CardProps): JSX.Element;
