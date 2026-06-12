import * as React from 'react';

export interface AvatarProps {
  /** Full name — used for initials + deterministic tint. */
  name?: string;
  src?: string | null;
  /** Pixel diameter. @default 36 */
  size?: number;
  style?: React.CSSProperties;
}

/** Circular avatar showing an image or auto-initials with a deterministic warm tint. */
export function Avatar(props: AvatarProps): JSX.Element;
