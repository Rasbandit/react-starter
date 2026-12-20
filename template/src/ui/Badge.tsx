import type { ReactNode } from "react";
import type { Tone } from "./scale";
import "./tone.css";
import "./badge.css";

interface BadgeProps {
  readonly children: ReactNode;
  /** A status tone, or "tint" for an accent with no status meaning. The text says the status; color only repeats it. */
  readonly variant?: Tone | "tint";
  /** "dot" puts a small round mark before the text (a live status: online, running). */
  readonly marker?: "none" | "dot";
}

/** A short status or count beside other content. */
export function Badge({ children, variant = "neutral", marker = "none" }: BadgeProps) {
  return (
    <span data-ui="badge" data-tone={variant}>
      {marker === "dot" ? <span data-ui="badge-dot" aria-hidden="true" /> : undefined}
      {children}
    </span>
  );
}
