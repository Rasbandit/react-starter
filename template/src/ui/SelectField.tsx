import { Field, FieldDescription, FieldLabel } from "@ui-sdk/react/field";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@ui-sdk/react/select";
import "./field.css";
import "./select.css";

/** One choice in a SelectField. */
export interface SelectOption {
  readonly value: string;
  readonly label: string;
}

interface SelectFieldProps {
  readonly label: string;
  readonly name: string;
  readonly options: readonly SelectOption[];
  /** Shown while nothing is chosen. */
  readonly placeholder: string;
  readonly description?: string;
  readonly defaultValue?: string;
}

/** Choose one value from a popup list, with typeahead and arrow keys. */
export function SelectField({
  label,
  name,
  options,
  placeholder,
  description,
  defaultValue,
}: SelectFieldProps) {
  return (
    <Field data-ui="field" name={name}>
      <FieldLabel data-ui="field-label">{label}</FieldLabel>
      <Select placeholder={placeholder} {...(defaultValue === undefined ? {} : { defaultValue })}>
        <SelectTrigger data-ui="field-control">
          <SelectValue />
        </SelectTrigger>
        <SelectContent data-ui="select-content">
          {options.map((option) => (
            <SelectItem data-ui="select-item" key={option.value} value={option.value}>
              {option.label}
            </SelectItem>
          ))}
        </SelectContent>
      </Select>
      {description === undefined ? undefined : (
        <FieldDescription data-ui="field-description">{description}</FieldDescription>
      )}
    </Field>
  );
}
