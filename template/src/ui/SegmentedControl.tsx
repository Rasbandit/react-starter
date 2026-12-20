import {
  SegmentedControl as Base,
  SegmentedControlIndicator,
  SegmentedControlItem,
} from "@ui-sdk/react/segmented-control";
import type { ChoiceOption } from "./choices";
import "./segmented.css";

interface SegmentedControlProps {
  /** Names the control for screen readers ("Which rooms"); the options say the rest. */
  readonly label: string;
  readonly options: readonly ChoiceOption[];
  readonly name?: string;
  readonly defaultValue?: string;
  /** With onValueChange, the control is controlled. */
  readonly value?: string | null;
  readonly onValueChange?: (value: string | null) => void;
  readonly disabled?: boolean;
}

/** Two to five options side by side, one chosen: a filter or a view switch that acts at once. */
export function SegmentedControl({ label, options, ...control }: SegmentedControlProps) {
  return (
    <Base data-ui="segmented" aria-label={label} {...control}>
      <SegmentedControlIndicator data-ui="segmented-indicator" />
      {options.map((option) => (
        <SegmentedControlItem
          data-ui="segmented-item"
          key={option.value}
          value={option.value}
          {...(option.disabled === true ? { disabled: true } : {})}
        >
          {option.label}
        </SegmentedControlItem>
      ))}
    </Base>
  );
}
