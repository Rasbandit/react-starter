import { Button as Base } from "@ui-sdk/react/button";
import { type ReactNode, useMemo } from "react";
import { reported } from "./reported";
import type { ControlSize } from "./scale";
import "./button.css";

/** The looks a button can take; the same data attributes style any ui-sdk trigger (dialog, select). */
export type ButtonVariant = "primary" | "secondary" | "outline" | "ghost" | "danger";

interface ButtonProps {
  readonly children: ReactNode;
  readonly variant?: ButtonVariant;
  readonly size?: ControlSize;
  readonly type?: "button" | "submit" | "reset";
  readonly disabled?: boolean;
  /** Names a button whose text is a symbol ("×") for screen readers; the name starts with what it shows, if text. */
  readonly label?: string;
  /** Return a Promise to keep the button pending (it ignores presses) until it settles. */
  readonly onClick?: () => unknown;
  /** Read to screen readers when an action takes over a second. */
  readonly pendingAnnouncement?: string;
}

/** Runs an action. Navigation is a Link. */
export function Button({
  children,
  variant = "primary",
  size = "md",
  type = "button",
  label,
  onClick,
  ...rest
}: ButtonProps) {
  const press = useMemo(
    () => (onClick === undefined ? {} : { onClick: reported(onClick) }),
    [onClick],
  );
  return (
    <Base
      data-ui="button"
      data-variant={variant}
      data-size={size}
      type={type}
      aria-label={label}
      {...rest}
      {...press}
    >
      {children}
    </Base>
  );
}
