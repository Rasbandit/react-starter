import { TabsList, TabsPanel, Tabs as Root, TabsTab } from "@ui-sdk/react/tabs";
import type { ReactNode } from "react";
import "./tabs.css";

/** One tab and its panel. */
export interface TabItem {
  readonly value: string;
  readonly label: string;
  readonly content: ReactNode;
}

interface TabsProps {
  /** Names the tab list for screen readers. */
  readonly label: string;
  readonly items: readonly TabItem[];
  readonly defaultValue?: string;
}

/** Related panels, one showing at a time; arrow keys move between tabs. */
export function Tabs({ label, items, defaultValue }: TabsProps) {
  return (
    <Root data-ui="tabs" {...(defaultValue === undefined ? {} : { defaultValue })}>
      <TabsList data-ui="tabs-list" aria-label={label}>
        {items.map((item) => (
          <TabsTab data-ui="tabs-tab" key={item.value} value={item.value}>
            {item.label}
          </TabsTab>
        ))}
      </TabsList>
      {items.map((item) => (
        <TabsPanel data-ui="tabs-panel" key={item.value} value={item.value}>
          {item.content}
        </TabsPanel>
      ))}
    </Root>
  );
}
