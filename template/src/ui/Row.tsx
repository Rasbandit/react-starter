import type { ReactNode } from "react";
import type { Space } from "./scale";
import "./layout.css";

interface RowProps {
  readonly children: ReactNode;
  readonly as?: "div" | "header" | "footer" | "nav";
  readonly gap?: Space;
  readonly justify?: "start" | "center" | "end" | "between";
  readonly align?: "start" | "center" | "end" | "baseline";
  /** Names a landmark (nav) for screen readers. */
  readonly label?: string;
}

/** Children side by side, wrapping onto new lines when the screen is narrow. */
export function Row({
  children,
  as: Tag = "div",
  gap = "sm",
  justify = "start",
  align = "center",
  label,
}: RowProps) {
  return (
    <Tag data-ui="row" data-gap={gap} data-justify={justify} data-align={align} aria-label={label}>
      {children}
    </Tag>
  );
}
