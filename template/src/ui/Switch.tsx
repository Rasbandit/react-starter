import { Switch as Base, SwitchThumb } from "@ui-sdk/react/switch";
import { ChoiceRow } from "./choices";

interface SwitchProps {
  /** Says what the setting is; it stays the same whether on or off. */
  readonly label: string;
  readonly name: string;
  readonly description?: string;
  readonly defaultChecked?: boolean;
  /** With onCheckedChange, the switch is controlled. */
  readonly checked?: boolean;
  readonly onCheckedChange?: (checked: boolean) => void;
  readonly disabled?: boolean;
}

/** A setting that takes effect as soon as it changes. */
export function Switch({ label, name, description, ...control }: SwitchProps) {
  return (
    <ChoiceRow label={label} description={description} name={name} weight="medium">
      {(labelId) => (
        <Base data-ui="switch" aria-labelledby={labelId} {...control}>
          <SwitchThumb data-ui="switch-thumb" />
        </Base>
      )}
    </ChoiceRow>
  );
}
