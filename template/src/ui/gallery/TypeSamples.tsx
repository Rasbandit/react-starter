import { Code } from "../Code";
import { Heading } from "../Heading";
import { Link, LinkProvider, type RenderLink } from "../Link";
import { Row } from "../Row";
import { Stack } from "../Stack";
import { Text } from "../Text";

/** Stands in for an app's router link (react-router's Link with `to={href}`): marks what it renders. */
const renderSampleLink: RenderLink = (props) => (
  <a
    href={props.href}
    data-router="sample"
    data-ui={props["data-ui"]}
    data-variant={props["data-variant"]}
    data-size={props["data-size"]}
    aria-current={props["aria-current"]}
  >
    {props.children}
  </a>
);

export function TypeSamples() {
  return (
    <Stack gap="sm">
      <Heading id="type" level={2}>
        Heading, Text, Link, Code
      </Heading>
      <Heading level={3}>Heading level 3</Heading>
      <Text variant="lead">Lead text introduces a page.</Text>
      <Text>Body text carries the content.</Text>
      <Text variant="muted">Muted text says less.</Text>
      <Text variant="small">Small text is for fine print.</Text>
      <Text>
        A <Link href="#buttons">link to the buttons</Link> sits inside a line; the{" "}
        <Link href="#type" current="page">
          current page
        </Link>{" "}
        is marked.
      </Text>
      <Text>
        Connect to <Code>play.example.com:38281</Code> and type it as shown.
      </Text>
      <LinkProvider render={renderSampleLink}>
        <Row>
          <Link href="/gallery.html" variant="primary">
            Primary link
          </Link>
          <Link href="/gallery.html" variant="secondary">
            Secondary link
          </Link>
          <Link href="/gallery.html" variant="outline" size="sm">
            Small outline link
          </Link>
          <Link href="/gallery.html" variant="ghost" size="lg">
            Large ghost link
          </Link>
          <Link href="/gallery.html" variant="danger">
            Danger link
          </Link>
        </Row>
      </LinkProvider>
    </Stack>
  );
}
