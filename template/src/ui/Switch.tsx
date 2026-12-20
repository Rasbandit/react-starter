import { Field, FieldDescription, FieldLabel } from "@ui-sdk/react/field";
import { Switch as Base, SwitchThumb } from "@ui-sdk/react/switch";
import "./field.css";
import "./switch.css";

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
    <Field data-ui="field" data-layout="inline" name={name}>
      <Base data-ui="switch" {...control}>
        <SwitchThumb data-ui="switch-thumb" />
      </Base>
      <FieldLabel data-ui="field-label">{label}</FieldLabel>
      {description === undefined ? undefined : (
        <FieldDescription data-ui="field-description">{description}</FieldDescription>
      )}
    </Field>
  );
}
