import {
  Menu as Root,
  MenuContent,
  MenuGroup,
  MenuGroupLabel,
  MenuItem,
  MenuTrigger,
} from "@ui-sdk/react/menu";
import { useMemo } from "react";
import type { ButtonVariant } from "./Button";
import { MenuLink } from "./Link";
import { reported } from "./reported";
import type { ControlSize } from "./scale";
import "./button.css";
import "./options.css";
import "./menu.css";

/** One row of a menu: it runs an action or goes somewhere. Labels are unique within a menu. */
export type MenuEntry =
  | {
      readonly label: string;
      /** Return a Promise to keep the menu open, the item pending, until it settles. */
      readonly onSelect: () => unknown;
      /** "danger" marks an action that destroys something. */
      readonly tone?: "danger";
    }
  | { readonly label: string; readonly href: string };

interface MenuProps {
  /** The text of the button that opens it. */
  readonly trigger: string;
  readonly items: readonly MenuEntry[];
  /** Heads the items and names their group (the signed-in person's name). */
  readonly heading?: string;
  readonly variant?: ButtonVariant;
  readonly size?: ControlSize;
}

function LinkItem({ label, href }: { readonly label: string; readonly href: string }) {
  const link = useMemo(() => <MenuLink href={href} />, [href]);
  return (
    <MenuItem value={label} data-ui="menu-item" render={link}>
      {label}
    </MenuItem>
  );
}

function row(entry: MenuEntry) {
  if ("href" in entry) {
    return <LinkItem key={entry.label} label={entry.label} href={entry.href} />;
  }
  return (
    <MenuItem
      key={entry.label}
      value={entry.label}
      data-ui="menu-item"
      destructive={entry.tone === "danger"}
      data-tone={entry.tone}
      onSelect={reported(entry.onSelect)}
    >
      {entry.label}
    </MenuItem>
  );
}

/** A button that opens a list of actions and links. Arrow keys move, Escape closes and focus returns to the button. */
export function Menu({ trigger, items, heading, variant = "secondary", size = "md" }: MenuProps) {
  const rows = items.map((entry) => row(entry));
  return (
    <Root>
      <MenuTrigger data-ui="button" data-variant={variant} data-size={size}>
        {trigger}
      </MenuTrigger>
      <MenuContent data-ui="options">
        {heading === undefined ? (
          rows
        ) : (
          <MenuGroup>
            <MenuGroupLabel data-ui="menu-heading">{heading}</MenuGroupLabel>
            {rows}
          </MenuGroup>
        )}
      </MenuContent>
    </Root>
  );
}
