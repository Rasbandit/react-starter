import type { ReactNode } from "react";
import { Heading } from "./Heading";
import "./card.css";

interface CardProps {
  readonly children: ReactNode;
  readonly title: string;
  /** The title's heading level under the section's heading. */
  readonly level?: 2 | 3;
}

/** A self-contained item (a plan, a result, a setting group) on a raised surface. */
export function Card({ children, title, level = 3 }: CardProps) {
  return (
    <article data-ui="card">
      <Heading level={level}>{title}</Heading>
      {children}
    </article>
  );
}
