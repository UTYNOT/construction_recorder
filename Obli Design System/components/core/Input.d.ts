import * as React from 'react';

export interface InputProps extends Omit<React.InputHTMLAttributes<HTMLInputElement>, 'size'> {
  label?: string;
  hint?: string;
  error?: string;
  iconLeft?: React.ReactNode;
  size?: 'sm' | 'md' | 'lg';
}

/** Text input with optional label, leading icon, hint/error text. Amber focus ring. */
export function Input(props: InputProps): JSX.Element;
