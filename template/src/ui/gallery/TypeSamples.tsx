import { Heading } from "../Heading";
import { Link } from "../Link";
import { Stack } from "../Stack";
import { Text } from "../Text";

export function TypeSamples() {
  return (
    <Stack gap="sm">
      <Heading level={2}>Heading, Text, Link</Heading>
      <Heading level={3}>Heading level 3</Heading>
      <Text variant="lead">Lead text introduces a page.</Text>
      <Text>Body text carries the content.</Text>
      <Text variant="muted">Muted text says less.</Text>
      <Text variant="small">Small text is for fine print.</Text>
      <Text>
        A <Link href="#buttons">link to the buttons</Link> sits inside a line.
      </Text>
    </Stack>
  );
}
