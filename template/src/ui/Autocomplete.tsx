import {
  Autocomplete as Root,
  AutocompleteContent,
  AutocompleteEmpty,
  AutocompleteInput,
  AutocompleteItem,
  AutocompleteList,
} from "@ui-sdk/react/autocomplete";
import { useMemo } from "react";
import { FieldFrame, type FieldFrameProps } from "./field-frame";
import "./options.css";

interface AutocompleteProps extends FieldFrameProps {
  readonly name: string;
  /** Suggestions, narrowed to those containing what is typed; a repeated one shows once. */
  readonly options: readonly string[];
  /** The text in the field: any text, not only an option. */
  readonly value: string;
  readonly onValueChange: (value: string) => void;
  readonly placeholder?: string;
  readonly required?: boolean;
  readonly disabled?: boolean;
}

/** A text input that suggests as you type and keeps free text (a SelectField takes only its options). */
export function Autocomplete({
  label,
  labelVisibility,
  name,
  description,
  error,
  options,
  placeholder,
  ...root
}: AutocompleteProps) {
  const unique = useMemo(() => [...new Set(options)], [options]);
  return (
    <FieldFrame
      label={label}
      labelVisibility={labelVisibility}
      name={name}
      description={description}
      error={error}
    >
      <Root name={name} items={unique} {...root}>
        <AutocompleteInput data-ui="field-control" type="text" placeholder={placeholder} />
        <AutocompleteContent data-ui="options">
          <AutocompleteEmpty data-ui="options-empty">No matching suggestions.</AutocompleteEmpty>
          <AutocompleteList>
            {(state) =>
              state.items
                .filter((item): item is string => typeof item === "string")
                .map((option) => (
                  <AutocompleteItem data-ui="option" key={option} value={option}>
                    {option}
                  </AutocompleteItem>
                ))
            }
          </AutocompleteList>
        </AutocompleteContent>
      </Root>
    </FieldFrame>
  );
}
