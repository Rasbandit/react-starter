// Template-owned. Shows a toast in the page's Toasts region, from anywhere (an event handler, a fetch's result).
import { toast, type ToastType } from "@ui-sdk/react/toast";
import type { Tone } from "./scale";

/** Each tone's toast type: notify() shows by it and Toasts reads the tone back, so the two cannot drift. */
const TOAST_TYPE: Readonly<Record<Tone, ToastType>> = {
  neutral: "default",
  info: "info",
  success: "success",
  warning: "warning",
  danger: "error",
};

function isTone(key: string): key is Tone {
  return key in TOAST_TYPE;
}

/** The tone of a toast of this type; one notify() did not show (a loading toast) reads as neutral. */
export function toneOfToast(type: string | undefined): Tone {
  return (
    Object.keys(TOAST_TYPE)
      .filter((key) => isTone(key))
      .find((tone) => TOAST_TYPE[tone] === type) ?? "neutral"
  );
}

interface NotifyOptions {
  /** "danger" is announced at once; other tones wait for a pause in what the screen reader is saying. */
  readonly tone?: Tone;
  /** More detail under the message. */
  readonly description?: string;
}

/** Tells the reader something happened ("Room created"); it goes away on its own. Returns the toast's id. */
export function notify(
  message: string,
  { tone = "neutral", description }: NotifyOptions = {},
): string {
  return toast(message, {
    type: TOAST_TYPE[tone],
    ...(description === undefined ? {} : { description }),
  });
}
