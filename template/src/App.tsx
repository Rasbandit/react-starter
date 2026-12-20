import { appName } from "./config";
import { Heading } from "./ui/Heading";
import { Link } from "./ui/Link";
import { Section } from "./ui/Section";
import { Text } from "./ui/Text";

export function App() {
  return (
    <Section label={appName} height="screen" width="text">
      <Heading level={1}>{appName}</Heading>
      <Text variant="lead">Built from the shared components in src/ui.</Text>
      <Text>
        See every component in the <Link href="/gallery.html">gallery</Link>.
      </Text>
    </Section>
  );
}
