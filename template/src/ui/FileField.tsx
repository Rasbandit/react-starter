import {
  FileInput,
  FileInputDropzone,
  FileInputItem,
  FileInputItemRemove,
  FileInputList,
  FileInputTrigger,
  formatFileSize,
} from "@ui-sdk/react/file-input";
import { FieldFrame, type FieldFrameProps } from "./field-frame";
import "./button.css";
import "./file.css";

interface FileFieldProps extends FieldFrameProps {
  /** The files to take, like the accept attribute: ".yaml,.yml", "image/*". Others are refused. */
  readonly accept?: string;
  /** "many" adds each new file to the list; "one" replaces the file it holds. */
  readonly select?: "one" | "many";
  /** With onValueChange, the field is controlled: pass [] to clear it after an upload. */
  readonly value?: readonly File[];
  readonly onValueChange?: (files: readonly File[]) => void;
  /** The drop zone's text, before the browse button. */
  readonly dropHint?: string;
  /** The browse button's text. */
  readonly browseLabel?: string;
  readonly required?: boolean;
  readonly disabled?: boolean;
}

/** Choose files with a button, or drop or paste them on the zone; the chosen files list under it, each removable. */
export function FileField({
  label,
  labelVisibility,
  name,
  description,
  error,
  select = "one",
  value,
  dropHint = "Drop a file here, or",
  browseLabel = "Choose a file",
  ...input
}: FileFieldProps) {
  return (
    <FieldFrame
      label={label}
      labelVisibility={labelVisibility}
      name={name}
      description={description}
      error={error}
    >
      <FileInput
        data-ui="file"
        multiple={select === "many"}
        {...(value === undefined ? {} : { value: [...value] })}
        {...input}
      >
        <FileInputDropzone data-ui="file-dropzone">
          {dropHint}
          <FileInputTrigger data-ui="button" data-variant="outline" data-size="sm">
            {browseLabel}
          </FileInputTrigger>
        </FileInputDropzone>
        <FileInputList data-ui="file-list" aria-label={label}>
          <FileInputItem data-ui="file-item">
            {({ file }) => (
              <>
                <span data-ui="file-name">{file.name}</span>
                <span data-ui="file-size">{formatFileSize(file.size)}</span>
                <FileInputItemRemove data-ui="button" data-variant="ghost" data-size="sm">
                  Remove
                </FileInputItemRemove>
              </>
            )}
          </FileInputItem>
        </FileInputList>
      </FileInput>
    </FieldFrame>
  );
}
