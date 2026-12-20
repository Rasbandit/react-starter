import type { ReactNode } from "react";
import "./type.css";

interface LinkProps {
  readonly children: ReactNode;
  /** The text names the destination ("Pricing"), never "click here". */
  readonly href: string;
}

/** A link to a page or a place on one. Actions are Buttons, not links. */
export function Link({ children, href }: LinkProps) {
  return (
    <a data-ui="link" href={href}>
      {children}
    </a>
  );
}
