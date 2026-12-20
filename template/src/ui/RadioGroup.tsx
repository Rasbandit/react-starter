import { Radio, RadioGroup as Base, RadioIndicator } from "@ui-sdk/react/radio";
import { ChoiceRow, type ChoiceOption, LegendSet, type LegendSetProps } from "./choices";

interface RadioGroupProps extends LegendSetProps {
  readonly name: string;
  readonly options: readonly ChoiceOption[];
  readonly defaultValue?: string;
  /** With onValueChange, the group is controlled; null checks nothing. */
  readonly value?: string | null;
  readonly onValueChange?: (value: string | null) => void;
  readonly required?: boolean;
}

/** Choose one of a few options, all in view (a SelectField hides a long list in a popup). Arrow keys move. */
export function RadioGroup({
  legend,
  legendVisibility,
  description,
  disabled,
  options,
  ...group
}: RadioGroupProps) {
  return (
    <LegendSet
      legend={legend}
      legendVisibility={legendVisibility}
      description={description}
      disabled={disabled}
    >
      {(ids) => (
        <Base data-ui="choices" {...ids} {...group}>
          {options.map((option) => (
            <ChoiceRow key={option.value} label={option.label}>
              {(labelId) => (
                <Radio
                  data-ui="radio"
                  value={option.value}
                  aria-labelledby={labelId}
                  {...(option.disabled === true ? { disabled: true } : {})}
                >
                  <RadioIndicator data-ui="radio-indicator" />
                </Radio>
              )}
            </ChoiceRow>
          ))}
        </Base>
      )}
    </LegendSet>
  );
}
