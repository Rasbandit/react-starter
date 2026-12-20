import { Badge } from "../Badge";
import { Card } from "../Card";
import { Heading } from "../Heading";
import { Row } from "../Row";
import { Stack } from "../Stack";
import { type TabItem, Tabs } from "../Tabs";
import { Text } from "../Text";

const tabs: readonly TabItem[] = [
  { value: "profile", label: "Profile", content: <Text>Profile settings.</Text> },
  { value: "billing", label: "Billing", content: <Text>Billing settings.</Text> },
];

export function SurfaceSamples() {
  return (
    <Stack gap="sm">
      <Heading level={2}>Card, Badge, Tabs</Heading>
      <Card title="Card title">
        <Text>Card content.</Text>
        <Row>
          <Badge>Neutral</Badge>
          <Badge variant="tint">Tint</Badge>
        </Row>
      </Card>
      <Tabs label="Account settings" items={tabs} />
    </Stack>
  );
}
