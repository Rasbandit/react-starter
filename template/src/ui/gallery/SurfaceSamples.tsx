import { Badge } from "../Badge";
import { Button } from "../Button";
import { Card } from "../Card";
import { Heading } from "../Heading";
import { Row } from "../Row";
import { Section } from "../Section";
import { Stack } from "../Stack";
import { type TabItem, Tabs } from "../Tabs";
import { Text } from "../Text";

const tabs: readonly TabItem[] = [
  { value: "profile", label: "Profile", content: <Text>Profile settings.</Text> },
  { value: "billing", label: "Billing", content: <Text>Billing settings.</Text> },
];

const cardActions = (
  <Button size="sm" variant="outline">
    New room
  </Button>
);

export function SurfaceSamples() {
  return (
    <Stack gap="sm">
      <Heading level={2}>Card, Badge, Tabs, Section</Heading>
      <Card title="Card title">
        <Text>Card content.</Text>
        <Row>
          <Badge>Neutral</Badge>
          <Badge variant="tint">Tint</Badge>
          <Badge variant="info">Info</Badge>
          <Badge variant="success">Success</Badge>
          <Badge variant="warning">Warning</Badge>
          <Badge variant="danger">Danger</Badge>
        </Row>
        <Row>
          <Badge variant="success" marker="dot">
            Online
          </Badge>
          <Badge variant="neutral" marker="dot">
            Offline
          </Badge>
        </Row>
      </Card>
      <Card title="Card with actions" level={2} actions={cardActions}>
        <Text>Actions sit beside the title and wrap under it on a narrow screen.</Text>
      </Card>
      <Tabs label="Account settings" items={tabs} />
      <Section label="Section sample" width="text">
        <Text>A Section pads a block of the page and gives it a width.</Text>
      </Section>
    </Stack>
  );
}
