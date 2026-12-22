import { Callout } from "./Callout";
import { Heading } from "./Heading";
import { Link } from "./Link";
import { Row } from "./Row";
import { Section } from "./Section";
import "./button.css";

function reload(): void {
  location.reload();
}

interface ErrorScreenProps {
  /** Its heading's level: 1 on a page of its own, lower where it is a sample. */
  readonly level?: 1 | 2 | 3;
}

/**
 * What a page shows once it stopped working: `mount()` puts it in place of a page that threw while rendering. A native
 * button keeps ui-sdk's out of the first load, and works when ui-sdk is what broke.
 */
export function ErrorScreen({ level = 1 }: ErrorScreenProps) {
  return (
    <Section label="Error" width="text">
      <Heading level={level}>This page stopped working</Heading>
      <Callout tone="danger" live="assertive">
        Reload it to try again. What you typed and did not save is lost.
      </Callout>
      <Row>
        <button
          type="button"
          data-ui="button"
          data-variant="primary"
          data-size="md"
          onClick={reload}
        >
          Reload
        </button>
        <Link href="/" variant="outline">
          Go to the start page
        </Link>
      </Row>
    </Section>
  );
}
