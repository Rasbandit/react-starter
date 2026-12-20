import type { ReactNode } from "react";
import type { Space } from "./scale";
import "./layout.css";

interface StackProps {
  readonly children: ReactNode;
  /** The element: pick the one that names the group (a list of cards is an "ul" of Stack items elsewhere). */
  readonly as?: "div" | "article" | "header" | "footer" | "nav" | "aside";
  readonly gap?: Space;
  readonly align?: "stretch" | "start" | "center";
  /** Names a landmark (nav, aside) for screen readers. */
  readonly label?: string;
}

/** Children in a column, a token gap apart. */
export function Stack({
  children,
  as: Tag = "div",
  gap = "md",
  align = "stretch",
  label,
}: StackProps) {
  return (
    <Tag data-ui="stack" data-gap={gap} data-align={align} aria-label={label}>
      {children}
    </Tag>
  );
}
