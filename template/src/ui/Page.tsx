import type { ReactNode } from "react";
import { Heading } from "./Heading";
import { Link } from "./Link";
import { Row } from "./Row";
import { Section } from "./Section";
import { Stack } from "./Stack";
import { Text } from "./Text";

interface PageProps {
  /** The page's one level 1 heading; it also names the section. */
  readonly title: string;
  /** A line under the title that says what the page is for. */
  readonly lead?: string;
  /** A link up to the page this one sits under ("Orders"). */
  readonly back?: { readonly href: string; readonly label: string };
  /** The page's main actions (Links or Buttons), under the lead. */
  readonly actions?: ReactNode;
  /** "text" for a form or a message, "page" for lists and tables. */
  readonly width?: "text" | "page";
  readonly children?: ReactNode;
}

/** One screen of the app: a Section with the page's header (back link, title, lead, actions), then its content. */
export function Page({ title, lead, back, actions, width = "page", children }: PageProps) {
  return (
    <Section label={title} width={width}>
      <Stack as="header" gap="sm">
        {back === undefined ? undefined : <Link href={back.href}>{back.label}</Link>}
        <Heading level={1}>{title}</Heading>
        {lead === undefined ? undefined : <Text variant="lead">{lead}</Text>}
        {actions === undefined ? undefined : <Row>{actions}</Row>}
      </Stack>
      {children}
    </Section>
  );
}
