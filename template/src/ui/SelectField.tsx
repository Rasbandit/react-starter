import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@ui-sdk/react/select";
import { FieldFrame, type FieldFrameProps } from "./field-frame";
import "./popup.css";
import "./select.css";

/** One choice in a SelectField: text only, for typeahead (the groups in view take a ChoiceOption). */
export interface SelectOption {
  readonly value: string;
  readonly label: string;
}

interface SelectFieldProps extends FieldFrameProps {
  readonly name: string;
  readonly options: readonly SelectOption[];
  /** Shown while nothing is chosen. */
  readonly placeholder: string;
  readonly defaultValue?: string;
  /** With onValueChange, the field is controlled; null shows the placeholder. */
  readonly value?: string | null;
  readonly onValueChange?: (value: string | null) => void;
  readonly disabled?: boolean;
}

/** Choose one value from a popup list, with typeahead and arrow keys. */
export function SelectField({
  label,
  labelVisibility,
  name,
  description,
  error,
  options,
  ...select
}: SelectFieldProps) {
  return (
    <FieldFrame
      label={label}
      labelVisibility={labelVisibility}
      name={name}
      description={description}
      error={error}
    >
      <Select {...select}>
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
    </FieldFrame>
  );
}
