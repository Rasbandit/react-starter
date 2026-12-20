import type { ReactNode } from "react";
import "./type.css";

interface TextProps {
  readonly children: ReactNode;
  readonly variant?: "body" | "lead" | "muted" | "small";
  /** "span" for text inside a line (a Row of label and value); "p" for a paragraph. */
  readonly as?: "p" | "span";
}

/** Body copy on the type scale. */
export function Text({ children, variant = "body", as: Tag = "p" }: TextProps) {
  return (
    <Tag data-ui="text" data-variant={variant}>
      {children}
    </Tag>
  );
}
