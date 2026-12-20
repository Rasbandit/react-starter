import { useCallback, useState } from "react";
import { Button, type ButtonVariant } from "../Button";
import { Dialog } from "../Dialog";
import { Heading } from "../Heading";
import { Menu, type MenuEntry } from "../Menu";
import { notify } from "../notify";
import { Row } from "../Row";
import { Stack } from "../Stack";
import { Text } from "../Text";

const variants: readonly ButtonVariant[] = ["primary", "secondary", "outline", "ghost", "danger"];

function announceSaved(): void {
  notify("Settings saved", { tone: "success", description: "They apply from the next game." });
}

function announceFailed(): void {
  notify("Could not save", { tone: "danger" });
}

const menuItems: readonly MenuEntry[] = [
  { label: "Settings", href: "/gallery.html" },
  { label: "Save", onSelect: announceSaved },
  { label: "Delete", onSelect: announceFailed, tone: "danger" },
];

/** A dialog the page opens from its own state (after an action), not from a trigger of its own. */
function ControlledDialog() {
  const [open, setOpen] = useState(false);
  const show = useCallback(() => {
    setOpen(true);
  }, []);
  return (
    <>
      <Button variant="outline" onClick={show}>
        Open from state
      </Button>
      <Dialog open={open} onOpenChange={setOpen} title="Opened by the page">
        <Text>The page holds open and closes it through onOpenChange.</Text>
      </Dialog>
    </>
  );
}

function MenuSamples() {
  return (
    <>
      <Heading id="menus" level={3}>
        Menu
      </Heading>
      <Row>
        {variants.map((variant) => (
          <Menu key={variant} trigger={`${variant} menu`} variant={variant} items={menuItems} />
        ))}
        <Menu trigger="small menu" size="sm" heading="With a heading" items={menuItems} />
        <Menu trigger="large menu" size="lg" items={menuItems} />
      </Row>
    </>
  );
}

export function ActionSamples() {
  return (
    <Stack gap="sm">
      <Heading id="buttons" level={2}>
        Button, Dialog, Menu, Row, Toasts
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
        <Button variant="ghost" label="Close the panel">
          ×
        </Button>
      </Row>
      <Row>
        <Dialog
          trigger="Open dialog"
          title="Dialog title"
          description="A description gives the task its context."
        >
          <Text>Dialog content.</Text>
        </Dialog>
        <ControlledDialog />
      </Row>
      <MenuSamples />
      <Row>
        <Button variant="secondary" onClick={announceSaved}>
          Show a toast
        </Button>
        <Button variant="secondary" onClick={announceFailed}>
          Show an error toast
        </Button>
      </Row>
    </Stack>
  );
}
