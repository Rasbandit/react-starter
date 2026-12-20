import { Checkbox, CheckboxGroup as Base, CheckboxIndicator } from "@ui-sdk/react/checkbox";
import { ChoiceRow, type ChoiceOption, LegendSet, type LegendSetProps } from "./choices";

interface CheckboxGroupProps extends LegendSetProps {
  readonly name: string;
  readonly options: readonly ChoiceOption[];
  readonly defaultValue?: readonly string[];
  /** With onValueChange, the group is controlled: the checked values, in the options' order. */
  readonly value?: readonly string[];
  readonly onValueChange?: (value: readonly string[]) => void;
  /** At least one must be checked to submit the form. */
  readonly required?: boolean;
}

/** Choose any number of options from a list in view. */
export function CheckboxGroup({
  legend,
  legendVisibility,
  description,
  disabled,
  options,
  value,
  defaultValue,
  ...group
}: CheckboxGroupProps) {
  return (
    <LegendSet
      legend={legend}
      legendVisibility={legendVisibility}
      description={description}
      disabled={disabled}
    >
      {/* No ids passed: the fieldset names the group, and ui-sdk names its own group from the same legend. */}
      {() => (
        <Base
          data-ui="choices"
          {...group}
          {...(value === undefined ? {} : { value: [...value] })}
          {...(defaultValue === undefined ? {} : { defaultValue: [...defaultValue] })}
        >
          {options.map((option) => (
            <ChoiceRow key={option.value} label={option.label}>
              {(labelId) => (
                <Checkbox
                  data-ui="check"
                  value={option.value}
                  aria-labelledby={labelId}
                  {...(option.disabled === true ? { disabled: true } : {})}
                >
                  <CheckboxIndicator data-ui="check-indicator">✓</CheckboxIndicator>
                </Checkbox>
              )}
            </ChoiceRow>
          ))}
        </Base>
      )}
    </LegendSet>
  );
}
