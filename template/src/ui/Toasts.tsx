import { Toast, ToastClose, ToastDescription, ToastRegion, ToastTitle } from "@ui-sdk/react/toast";
import type { ReactNode } from "react";
import type { Tone } from "./scale";
import "./button.css";
import "./tone.css";
import "./toast.css";

const TONE: Readonly<Record<string, Tone>> = {
  info: "info",
  success: "success",
  warning: "warning",
  error: "danger",
};

/** One toast: its tone from its type, the message, the detail and a close button. */
function renderToast({ type }: { readonly type?: string }): ReactNode {
  return (
    <Toast data-ui="toast" data-tone={TONE[type ?? ""] ?? "neutral"}>
      <ToastTitle data-ui="toast-title" />
      <ToastDescription data-ui="toast-description" />
      <ToastClose data-ui="button" data-variant="ghost" data-size="sm">
        Close
      </ToastClose>
    </Toast>
  );
}

interface ToastsProps {
  /** Names the region for screen readers; F6 moves focus into it and back. */
  readonly label?: string;
}

/** Where `notify()` shows its toasts: place it once, at the end of the app. The newest is at the bottom. */
export function Toasts({ label = "Notifications" }: ToastsProps) {
  return (
    <ToastRegion
      data-ui="toasts"
      aria-label={label}
      side="bottom"
      align="end"
      maxVisible={3}
      expanded
    >
      {renderToast}
    </ToastRegion>
  );
}
