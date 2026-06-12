import * as React from 'react';

export type IconName =
  | 'mic' | 'mic-off' | 'play' | 'pause' | 'file-text' | 'check' | 'check-circle'
  | 'plus' | 'search' | 'chevron-right' | 'chevron-down' | 'arrow-right' | 'arrow-up-right'
  | 'refresh' | 'sync' | 'map-pin' | 'clock' | 'hard-hat' | 'bell' | 'user' | 'send'
  | 'camera' | 'paperclip' | 'more-horizontal' | 'layout-grid' | 'inbox' | 'filter'
  | 'x' | 'settings' | 'link' | 'alert-triangle' | 'building';

export interface IconProps {
  name: IconName;
  /** Pixel size (square). @default 20 */
  size?: number;
  strokeWidth?: number;
  color?: string;
  style?: React.CSSProperties;
}

/** Lucide-style line icon, 2px stroke on a 24px grid. Curated field/RFI set. */
export function Icon(props: IconProps): JSX.Element;
export const ICON_NAMES: string[];
