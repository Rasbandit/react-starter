// Template-owned. The parts Fieldset, Checkbox, RadioGroup, CheckboxGroup and SegmentedControl share: a native fieldset
// named by its legend (with the ids a group inside needs to point at it), a choice row (a box and its label), and the
// option lists those groups take. useId's ids start with "_", so each gets a letter in front (html-validate valid-id).
import { Field, FieldDescription, FieldLabel, FieldLegend, FieldSet } from "@ui-sdk/react/field";
import { useId, type ReactNode } from "react";
import type { LabelVisibility } from "./scale";
import "./field.css";
import "./switch.css";
import "./check.css";

/** The props of a set of fields or choices under one legend. */
export interface LegendSetProps {
  /** Names the group: screen readers read it before each control inside. */
  readonly legend: string;
  readonly legendVisibility?: LabelVisibility;
  readonly description?: string;
  /** Disables every control inside at once (while saving, or when the options are locked). */
  readonly disabled?: boolean;
}

/** The ids of a set's legend and description, for a group inside to name itself by (aria-labelledby). */
interface LegendIds {
  readonly "aria-labelledby": string;
  readonly "aria-describedby"?: string;
}

/** LegendSet's own props: a group passes its legend props on as they came, unset ones included. */
type LegendInput = { readonly [K in keyof LegendSetProps]?: LegendSetProps[K] | undefined } & {
  readonly legend: string;
  readonly children: (ids: LegendIds) => ReactNode;
};

export function LegendSet({
  children,
  legend,
  legendVisibility = "visible",
  description,
  disabled,
}: LegendInput) {
  const id = `set${useId()}`;
  const ids: LegendIds = {
    "aria-labelledby": `${id}-legend`,
    ...(description === undefined ? {} : { "aria-describedby": `${id}-description` }),
  };
  return (
    <FieldSet data-ui="fieldset" {...(disabled === undefined ? {} : { disabled })}>
      <FieldLegend data-ui="field-label" data-visibility={legendVisibility} id={`${id}-legend`}>
        {legend}
      </FieldLegend>
      {description === undefined ? undefined : (
        <FieldDescription data-ui="field-description" id={`${id}-description`}>
          {description}
        </FieldDescription>
      )}
      {children(ids)}
    </FieldSet>
  );
}

/** One choice in a RadioGroup, CheckboxGroup or SegmentedControl. */
export interface ChoiceOption {
  readonly value: string;
  /** A ReactNode, so a choice can carry a count (`<>Active <Badge>3</Badge></>`). */
  readonly label: ReactNode;
  readonly disabled?: boolean;
}

interface ChoiceRowProps {
  readonly label: ReactNode;
  readonly description?: string | undefined;
  readonly name?: string | undefined;
  /** "regular" for a choice among others (a checkbox or radio row); "medium" for a setting that stands alone (a Switch). */
  readonly weight?: "regular" | "medium";
  /** Renders the box, named by the label's id (aria-labelledby): a label's for= does not name an ARIA widget. */
  readonly children: (labelId: string) => ReactNode;
}

/** A checkbox, radio or switch and its label in a row; pressing the label presses the control. */
export function ChoiceRow({
  label,
  description,
  name,
  weight = "regular",
  children,
}: ChoiceRowProps) {
  const id = `choice${useId()}`;
  return (
    <Field data-ui="field" data-layout="inline" {...(name === undefined ? {} : { name })}>
      {children(id)}
      <FieldLabel data-ui="field-label" data-weight={weight} id={id}>
        {label}
      </FieldLabel>
      {description === undefined ? undefined : (
        <FieldDescription data-ui="field-description">{description}</FieldDescription>
      )}
    </Field>
  );
}
