import { Button, type ButtonVariant } from "../Button";
import { Dialog } from "../Dialog";
import { Heading } from "../Heading";
import { Row } from "../Row";
import { Stack } from "../Stack";
import { Text } from "../Text";

const variants: readonly ButtonVariant[] = ["primary", "secondary", "outline", "ghost", "danger"];

export function ActionSamples() {
  return (
    <Stack gap="sm">
      <Heading id="buttons" level={2}>
        Button, Dialog, Row
      </Heading>
      <Row>
        {variants.map((variant) => (
          <Button key={variant} variant={variant}>
            {variant}
          </Button>
        ))}
      </Row>
      <Row>
        <Button size="sm">small</Button>
        <Button size="lg">large</Button>
        <Button disabled>disabled</Button>
      </Row>
      <Row>
        <Dialog
          trigger="Open dialog"
          title="Dialog title"
          description="A description gives the task its context."
        >
          <Text>Dialog content.</Text>
        </Dialog>
      </Row>
    </Stack>
  );
}
