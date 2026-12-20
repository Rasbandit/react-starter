import type { ReactNode } from "react";
import "./layout.css";

interface SectionProps {
  readonly children: ReactNode;
  /** The section's name for screen readers: usually the text of its heading. */
  readonly label: string;
  /** "screen": at least one screen tall, content centred, and checked to fit every screen size (tests/fit.spec.ts). */
  readonly height?: "content" | "screen";
  /** "text": a readable measure for prose and forms; "page": the page's full width. */
  readonly width?: "text" | "page";
}

/** A block of the page: padding, a width and a height policy. Sections size themselves to their content. */
export function Section({ children, label, height = "content", width = "page" }: SectionProps) {
  return (
    <section data-ui="section" data-height={height} aria-label={label}>
      <div
        data-ui="section-body"
        data-width={width}
        data-fit={height === "screen" ? "" : undefined}
      >
        {children}
      </div>
    </section>
  );
}
