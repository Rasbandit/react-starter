// Template-owned. The token steps components accept as props; each maps to a custom property in tokens.css.

/** A step of the space scale (--space-*). */
export type Space = "none" | "xs" | "sm" | "md" | "lg" | "xl" | "2xl";

/** A control's height (--size-control-*). */
export type ControlSize = "sm" | "md" | "lg";

/** What a status says, for Badge, Callout and toasts (--color-<tone>-*); "neutral" says nothing in particular. */
export type Tone = "neutral" | "info" | "success" | "warning" | "danger";

/** Whether a label shows or is read to screen readers only (a field in a table cell, a search box with a button). */
export type LabelVisibility = "visible" | "hidden";
