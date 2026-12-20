import {
  Dialog as Root,
  DialogBackdrop,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogTitle,
  DialogTrigger,
} from "@ui-sdk/react/dialog";
import type { ReactNode } from "react";
import type { ButtonVariant } from "./Button";
import "./button.css";
import "./dialog.css";

interface DialogProps {
  readonly children: ReactNode;
  /** The text of the button that opens it. */
  readonly trigger: string;
  readonly triggerVariant?: ButtonVariant;
  /** Names the dialog for screen readers and shows as its heading. */
  readonly title: string;
  readonly description?: string;
  readonly closeLabel?: string;
}

/** A focused task over the page. Escape, a press outside or Close dismiss it; focus returns to the trigger. */
export function Dialog({
  children,
  trigger,
  triggerVariant = "secondary",
  title,
  description,
  closeLabel = "Close",
}: DialogProps) {
  return (
    <Root>
      <DialogTrigger data-ui="button" data-variant={triggerVariant} data-size="md">
        {trigger}
      </DialogTrigger>
      <DialogBackdrop data-ui="dialog-backdrop" />
      <DialogContent data-ui="dialog">
        <DialogTitle data-ui="dialog-title">{title}</DialogTitle>
        {description === undefined ? undefined : (
          <DialogDescription data-ui="dialog-description">{description}</DialogDescription>
        )}
        {children}
        <DialogClose data-ui="button" data-variant="outline" data-size="md">
          {closeLabel}
        </DialogClose>
      </DialogContent>
    </Root>
  );
}
