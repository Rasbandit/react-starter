// Template-owned. The frame every labelled field shares: the label, the control, help and errors, wired together by
// ui-sdk's Field. TextField, NumberField, SelectField, Autocomplete and Slider render their control inside it.
import { Field, FieldDescription, FieldError, FieldLabel } from "@ui-sdk/react/field";
import type { ReactNode } from "react";
import type { LabelVisibility } from "./scale";
import "./field.css";

/** The props every labelled field takes. */
export interface FieldFrameProps {
  readonly label: string;
  readonly labelVisibility?: LabelVisibility;
  readonly name?: string;
  /** Help under the field; errors show below it. */
  readonly description?: string;
  /**
   * An error from the server: shown at once, and the field reads as invalid until you pass undefined (clear it when
   * the value changes or the form is sent again). While it is set, the browser's own checks stay hidden.
   */
  readonly error?: string;
}

/** FieldFrame's own props: a field passes its frame props on as they came, unset ones included. */
type FrameInput = { readonly [K in keyof FieldFrameProps]: FieldFrameProps[K] | undefined } & {
  readonly children: ReactNode;
};

export function FieldFrame({
  children,
  label,
  labelVisibility = "visible",
  name,
  description,
  error,
}: FrameInput) {
  return (
    <Field
      data-ui="field"
      {...(name === undefined ? {} : { name })}
      {...(error === undefined ? {} : { invalid: true })}
    >
      <FieldLabel data-ui="field-label" data-visibility={labelVisibility}>
        {label}
      </FieldLabel>
      {children}
      {description === undefined ? undefined : (
        <FieldDescription data-ui="field-description">{description}</FieldDescription>
      )}
      <FieldError data-ui="field-error" />
      {error === undefined ? undefined : (
        <FieldError data-ui="field-error" match>
          {error}
        </FieldError>
      )}
    </Field>
  );
}
