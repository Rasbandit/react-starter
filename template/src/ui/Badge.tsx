import type { ReactNode } from "react";
import "./badge.css";

interface BadgeProps {
  readonly children: ReactNode;
  readonly variant?: "neutral" | "tint";
}

/** A short status or count beside other content. */
export function Badge({ children, variant = "neutral" }: BadgeProps) {
  return (
    <span data-ui="badge" data-variant={variant}>
      {children}
    </span>
  );
}
