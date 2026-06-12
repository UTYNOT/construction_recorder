import * as React from 'react';

export interface TagProps {
  children?: React.ReactNode;
  icon?: React.ReactNode;
  /** When set, renders a remove ✕ button. */
  onRemove?: (() => void) | null;
  style?: React.CSSProperties;
}

/** Mono metadata chip for spec references, grid locations, and trades. Optional icon + removable. */
export function Tag(props: TagProps): JSX.Element;
