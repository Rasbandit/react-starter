// Template-owned. Shows a toast in the page's Toasts region, from anywhere (an event handler, a fetch's result).
import { toast } from "@ui-sdk/react/toast";
import type { Tone } from "./scale";

interface NotifyOptions {
  /** "danger" is announced at once; other tones wait for a pause in what the screen reader is saying. */
  readonly tone?: Tone;
  /** More detail under the message. */
  readonly description?: string;
}

const SHOW = {
  neutral: toast,
  info: toast.info,
  success: toast.success,
  warning: toast.warning,
  danger: toast.error,
} as const;

/** Tells the reader something happened ("Room created"); it goes away on its own. Returns the toast's id. */
export function notify(
  message: string,
  { tone = "neutral", description }: NotifyOptions = {},
): string {
  return SHOW[tone](message, description === undefined ? {} : { description });
}
