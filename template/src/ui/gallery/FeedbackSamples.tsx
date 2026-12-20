import { Callout } from "../Callout";
import { Heading } from "../Heading";
import { Progress } from "../Progress";
import { Row } from "../Row";
import { Spinner } from "../Spinner";
import { Stack } from "../Stack";
import { Text } from "../Text";

export function FeedbackSamples() {
  return (
    <Stack gap="sm">
      <Heading id="feedback" level={2}>
        Callout, Progress, Spinner
      </Heading>
      <Callout title="Demo data.">
        Nothing here is a real room: the development stub made it up.
      </Callout>
      <Callout tone="info">The host can still change the options.</Callout>
      <Callout tone="success" live="polite">
        The room is ready. Connect your game now.
      </Callout>
      <Callout tone="warning">The host paused this room; checks resume when it continues.</Callout>
      <Callout tone="danger" title="Could not join." live="assertive">
        The link has expired. Ask the host for a new one.
      </Callout>
      <Progress label="Upload" value={40} />
      <Progress label="Checks found" value={12} max={48} display="count" />
      <Progress label="Generating" value={null} />
      <Row>
        <Spinner />
        <Text as="span">Waiting for the host to start...</Text>
      </Row>
    </Stack>
  );
}
