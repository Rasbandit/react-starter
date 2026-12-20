import { Checkbox as Base, CheckboxIndicator } from "@ui-sdk/react/checkbox";
import { useCallback } from "react";
import { ChoiceRow } from "./choices";

interface CheckboxProps {
  /** Says what checking it means ("Keep a spoiler log"). */
  readonly label: string;
  readonly name?: string;
  /** What it submits while checked (defaults to "on"). */
  readonly value?: string;
  readonly description?: string;
  readonly defaultChecked?: boolean;
  /** With onCheckedChange, the checkbox is controlled. */
  readonly checked?: boolean;
  readonly onCheckedChange?: (checked: boolean) => void;
  readonly required?: boolean;
  readonly disabled?: boolean;
}

/** One yes-or-no choice that takes effect when its form is saved (a Switch acts at once). */
export function Checkbox({ label, name, description, onCheckedChange, ...control }: CheckboxProps) {
  // ui-sdk's state can be "indeterminate"; a single Checkbox only reports checked or not.
  const change = useCallback(
    (checked: boolean | "indeterminate") => {
      onCheckedChange?.(checked === true);
    },
    [onCheckedChange],
  );
  return (
    <ChoiceRow label={label} description={description} name={name}>
      {(labelId) => (
        <Base data-ui="check" aria-labelledby={labelId} {...control} onCheckedChange={change}>
          <CheckboxIndicator data-ui="check-indicator">✓</CheckboxIndicator>
        </Base>
      )}
    </ChoiceRow>
  );
}
