import {
  NumberInput,
  NumberInputControl,
  NumberInputDecrement,
  NumberInputGroup,
  NumberInputIncrement,
} from "@ui-sdk/react/number-input";
import { FieldFrame, type FieldFrameProps } from "./field-frame";
import "./button.css";

interface NumberFieldProps extends FieldFrameProps {
  readonly name: string;
  readonly min?: number;
  readonly max?: number;
  /** How far the step buttons and arrow keys move; a typed value snaps to it. */
  readonly step?: number;
  /** null is an empty field. With onValueChange, the field is controlled. */
  readonly value?: number | null;
  readonly defaultValue?: number | null;
  readonly onValueChange?: (value: number | null) => void;
  readonly required?: boolean;
  readonly disabled?: boolean;
}

/** A labelled number with step buttons; a typed value is clamped to min and max when the field is left. */
export function NumberField({
  label,
  labelVisibility,
  name,
  description,
  error,
  ...control
}: NumberFieldProps) {
  return (
    <FieldFrame
      label={label}
      labelVisibility={labelVisibility}
      name={name}
      description={description}
      error={error}
    >
      <NumberInput {...control}>
        <NumberInputGroup data-ui="field-group">
          <NumberInputDecrement
            data-ui="button"
            data-variant="ghost"
            data-size="sm"
            aria-label={`Decrease ${label}`}
          >
            −
          </NumberInputDecrement>
          <NumberInputControl data-ui="field-control" />
          <NumberInputIncrement
            data-ui="button"
            data-variant="ghost"
            data-size="sm"
            aria-label={`Increase ${label}`}
          >
            +
          </NumberInputIncrement>
        </NumberInputGroup>
      </NumberInput>
    </FieldFrame>
  );
}
