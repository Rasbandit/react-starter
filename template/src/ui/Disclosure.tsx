import { Collapsible, CollapsiblePanel, CollapsibleTrigger } from "@ui-sdk/react/collapsible";
import type { ReactNode } from "react";
import "./disclosure.css";

interface DisclosureProps {
  readonly children: ReactNode;
  /** The button's text: names what opens ("More options", "3 warnings"). */
  readonly summary: ReactNode;
  readonly defaultOpen?: boolean;
}

/** Content that stays folded until asked for: extra options, details, a long list. */
export function Disclosure({ children, summary, defaultOpen }: DisclosureProps) {
  return (
    <Collapsible data-ui="disclosure" {...(defaultOpen === undefined ? {} : { defaultOpen })}>
      <CollapsibleTrigger data-ui="disclosure-trigger">
        <span data-ui="disclosure-mark" aria-hidden="true" />
        {summary}
      </CollapsibleTrigger>
      <CollapsiblePanel data-ui="disclosure-panel">{children}</CollapsiblePanel>
    </Collapsible>
  );
}
