import type { ReactNode } from "react";
import { AppShell } from "../AppShell";
import { Heading } from "../Heading";
import { Link } from "../Link";
import { Menu, type MenuEntry } from "../Menu";
import { notify } from "../notify";
import { Section } from "../Section";
import { Text } from "../Text";
import { Toasts } from "../Toasts";

const nav = (
  <>
    <Link href="#type">Type</Link>
    <Link href="#buttons">Actions</Link>
    <Link href="#feedback">Feedback</Link>
    <Link href="#data">Data</Link>
    <Link href="#forms">Forms</Link>
    <Link href="#choices">Choices</Link>
    {/* The last link is current, so on a phone the nav row starts scrolled to it. */}
    <Link href="#menus" current="page">
      Menus
    </Link>
  </>
);

const brand = <Link href="/gallery.html">Gallery</Link>;
function announceLogOut(): void {
  notify("Logged out");
}

const account: readonly MenuEntry[] = [
  { label: "Profile", href: "#type" },
  { label: "Log out", onSelect: announceLogOut },
];
const actions = (
  <>
    <Link href="/" variant="outline" size="sm">
      Home
    </Link>
    <Menu trigger="Ada" heading="Ada Lovelace" items={account} size="sm" />
  </>
);
const footer = <Text variant="small">AppShell: brand, nav, actions, main and this footer.</Text>;

/** The gallery page's frame: an AppShell around one Section, and the Toasts region. */
export function GalleryShell({ children }: { readonly children: ReactNode }) {
  return (
    <AppShell brand={brand} nav={nav} navLabel="Gallery sections" actions={actions} footer={footer}>
      <Section label="Gallery" width="text">
        <Heading level={1}>Gallery</Heading>
        <Text variant="lead">
          Every shared component and variant. Every block is a Stack in one Section.
        </Text>
        {children}
      </Section>
      <Toasts />
    </AppShell>
  );
}
