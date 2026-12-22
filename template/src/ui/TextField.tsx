import { Input } from "@ui-sdk/react/input";
import {
  PasswordInput,
  PasswordInputControl,
  PasswordInputToggle,
} from "@ui-sdk/react/password-input";
import { Textarea } from "@ui-sdk/react/textarea";
import { FieldFrame, type FieldFrameProps } from "./field-frame";
import "./button.css";

/** The kinds of text a TextField takes; "multiline" is a textarea that grows as you type. */
type TextType = "text" | "email" | "tel" | "url" | "search" | "password" | "multiline";

/** The control's own props: the same on an input, a textarea and a password input. */
interface ControlProps {
  readonly required?: boolean;
  readonly disabled?: boolean;
  readonly autoComplete?: string;
  readonly placeholder?: string;
  readonly maxLength?: number;
  /** For text that is not words (a code): "characters" asks a phone keyboard for capitals. */
  readonly autoCapitalize?: "off" | "sentences" | "words" | "characters";
  /** False stops spell checking and a phone's autocorrect from changing what was typed. */
  readonly spellCheck?: boolean;
  readonly defaultValue?: string;
  /** With onValueChange, the field is controlled: it shows this value. */
  readonly value?: string;
  readonly onValueChange?: (value: string) => void;
}

interface TextFieldProps extends ControlProps, FieldFrameProps {
  readonly name: string;
  readonly type?: TextType;
  /** The password toggle's text; it stays the same while shown (screen readers hear its pressed state). */
  readonly revealLabel?: string;
}

function Control({
  type,
  revealLabel,
  ...control
}: ControlProps & { readonly type: TextType; readonly revealLabel: string }) {
  if (type === "multiline") {
    return <Textarea data-ui="field-control" autoResize {...control} />;
  }
  if (type === "password") {
    const { placeholder, maxLength, ...field } = control;
    return (
      <PasswordInput data-ui="field-group" {...field}>
        <PasswordInputControl
          data-ui="field-control"
          placeholder={placeholder}
          maxLength={maxLength}
        />
        <PasswordInputToggle data-ui="button" data-variant="ghost" data-size="sm">
          {revealLabel}
        </PasswordInputToggle>
      </PasswordInput>
    );
  }
  return <Input data-ui="field-control" type={type} {...control} />;
}

/** A labelled text input with its description and validation errors wired for screen readers. */
export function TextField({
  label,
  labelVisibility,
  name,
  type = "text",
  description,
  error,
  revealLabel = "Show password",
  ...control
}: TextFieldProps) {
  return (
    <FieldFrame
      label={label}
      labelVisibility={labelVisibility}
      name={name}
      description={description}
      error={error}
    >
      <Control type={type} revealLabel={revealLabel} {...control} />
    </FieldFrame>
  );
}
