import { Field, FieldDescription, FieldError, FieldLabel } from "@ui-sdk/react/field";
import { Input } from "@ui-sdk/react/input";
import { Textarea } from "@ui-sdk/react/textarea";
import "./field.css";

interface TextFieldProps {
  readonly label: string;
  readonly name: string;
  /** "multiline" is a textarea that grows as you type. */
  readonly type?: "text" | "email" | "tel" | "url" | "search" | "multiline";
  /** Help under the field; errors show below it. */
  readonly description?: string;
  readonly required?: boolean;
  readonly autoComplete?: string;
  readonly defaultValue?: string;
  /** An error from the server: shown at once, cleared when the value changes. */
  readonly error?: string;
}

/** A labelled text input with its description and validation errors wired for screen readers. */
export function TextField({
  label,
  name,
  type = "text",
  description,
  error,
  ...control
}: TextFieldProps) {
  return (
    <Field data-ui="field" name={name} {...(error === undefined ? {} : { invalid: true })}>
      <FieldLabel data-ui="field-label">{label}</FieldLabel>
      {type === "multiline" ? (
        <Textarea data-ui="field-control" autoResize {...control} />
      ) : (
        <Input data-ui="field-control" type={type} {...control} />
      )}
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
