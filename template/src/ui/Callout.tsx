import type { ReactNode } from "react";
import type { Tone } from "./scale";
import "./tone.css";
import "./callout.css";

interface CalloutProps {
  readonly children: ReactNode;
  readonly tone?: Tone;
  /** A short bold lead ("Demo data."), read before the text. */
  readonly title?: string;
  /**
   * How screen readers hear it: "off" is a note that was there from the start; "polite" announces a change at the
   * next pause (a status that appears later); "assertive" interrupts (an error after a submit).
   */
  readonly live?: "off" | "polite" | "assertive";
}

const ROLE = { off: "note", polite: "status", assertive: "alert" } as const;

/** A box that stands out from the text around it: a note, a warning, a result, an error. */
export function Callout({ children, tone = "neutral", title, live = "off" }: CalloutProps) {
  return (
    <div data-ui="callout" data-tone={tone} role={ROLE[live]}>
      {title === undefined ? undefined : <strong data-ui="callout-title">{title}</strong>}
      {children}
    </div>
  );
}
