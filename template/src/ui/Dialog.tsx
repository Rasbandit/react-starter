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

/** Who opens it: its own trigger button, or the app's state (open after an action, a route, a selection). */
type Opener =
  | {
      /** The text of the button that opens it. */
      readonly trigger: string;
      readonly triggerVariant?: ButtonVariant;
    }
  | {
      readonly open: boolean;
      /** Runs when Escape, a press outside or Close wants it shut: set open to false. */
      readonly onOpenChange: (open: boolean) => void;
    };

type DialogProps = Opener & {
  readonly children: ReactNode;
  /** Names the dialog for screen readers and shows as its heading. */
  readonly title: string;
  readonly description?: string;
  readonly closeLabel?: string;
};

/** A focused task over the page. Escape, a press outside or Close dismiss it; focus returns to where it was. */
export function Dialog({
  children,
  title,
  description,
  closeLabel = "Close",
  ...opener
}: DialogProps) {
  return (
    <Root {...("open" in opener ? opener : {})}>
      {"trigger" in opener ? (
        <DialogTrigger
          data-ui="button"
          data-variant={opener.triggerVariant ?? "secondary"}
          data-size="md"
        >
          {opener.trigger}
        </DialogTrigger>
      ) : undefined}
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
