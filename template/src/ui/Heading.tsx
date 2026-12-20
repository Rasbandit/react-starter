import type { ReactNode } from "react";
import "./type.css";

interface HeadingProps {
  readonly children: ReactNode;
  /** One level 1 per page; levels go down one step at a time. */
  readonly level: 1 | 2 | 3;
  readonly id?: string;
}

/** A heading on the type scale. */
export function Heading({ children, level, id }: HeadingProps) {
  const Tag = `h${level}` as const;
  return (
    <Tag data-ui="heading" data-level={level} id={id}>
      {children}
    </Tag>
  );
}
