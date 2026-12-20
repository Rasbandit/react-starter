import type { ReactNode } from "react";
import { Heading } from "./Heading";
import "./card.css";

interface CardProps {
  readonly children: ReactNode;
  readonly title: string;
  /** The title's heading level under the section's heading. */
  readonly level?: 2 | 3;
  /** Controls beside the title (a filter, a "New" button); they wrap under it on a narrow screen. */
  readonly actions?: ReactNode;
}

/** A self-contained item (a plan, a result, a setting group) on a raised surface. */
export function Card({ children, title, level = 3, actions }: CardProps) {
  return (
    <article data-ui="card">
      {actions === undefined ? (
        <Heading level={level}>{title}</Heading>
      ) : (
        <div data-ui="card-header">
          <Heading level={level}>{title}</Heading>
          {actions}
        </div>
      )}
      {children}
    </article>
  );
}
