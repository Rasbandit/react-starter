import type { ReactNode } from "react";
import type { Space } from "./scale";
import "./layout.css";
import "./list.css";

interface ListProps {
  /** ListItems only. */
  readonly children: ReactNode;
  /** "ol" when the order means something (steps, a ranking, a log). */
  readonly as?: "ul" | "ol";
  /** "plain": no markers; "marker": bullets or numbers; "divided": rows split by a hairline (a list of records). */
  readonly variant?: "plain" | "marker" | "divided";
  readonly gap?: Space;
  /** Names the list for screen readers when no heading above it does. */
  readonly label?: string;
}

/** A list of items, styled by variant. */
export function List({
  children,
  as: Tag = "ul",
  variant = "plain",
  gap = "sm",
  label,
}: ListProps) {
  return (
    <Tag data-ui="list" data-variant={variant} data-gap={gap} aria-label={label}>
      {children}
    </Tag>
  );
}

interface ListItemProps {
  readonly children: ReactNode;
}

/** One item of a List. */
export function ListItem({ children }: ListItemProps) {
  return <li data-ui="list-item">{children}</li>;
}
