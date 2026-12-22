import { type ReactNode, type SubmitEvent, useCallback, useRef, useState } from "react";
import { Button } from "./Button";
import { Callout } from "./Callout";
import { Row } from "./Row";
import { reported } from "./reported";
import { toError } from "./to-error";
import "./layout.css";

interface FormProps {
  /** The fields, in a column. */
  readonly children: ReactNode;
  /** Names the form for screen readers ("New order"). */
  readonly label: string;
  /** The submit button's text: says what happens ("Add order"). */
  readonly submitLabel: string;
  /**
   * Runs once the browser's own checks (required, maxLength) pass; until its promise settles the form takes no other. When
   * it rejects (`request()` does, with what the server said), the form shows why and onError (mount.tsx) hears of it.
   */
  readonly onSubmit: () => Promise<unknown> | void;
  /** Why the last try failed, above the button, when the page knows better than the rejection's message. */
  readonly error?: string;
}

/** Fields in a column with one submit button under them. */
export function Form({ children, label, submitLabel, onSubmit, error }: FormProps) {
  const [status, setStatus] = useState<"ready" | "sending">("ready");
  const [failure, setFailure] = useState<string>();
  const sending = useRef(false);
  const submit = useCallback(
    (event: SubmitEvent<HTMLFormElement>) => {
      event.preventDefault();
      if (sending.current) {
        return;
      }
      sending.current = true;
      setStatus("sending");
      setFailure(undefined);
      void (async () => {
        try {
          await reported(onSubmit)();
        } catch (thrown) {
          setFailure(toError(thrown).message);
        } finally {
          sending.current = false;
          setStatus("ready");
        }
      })();
    },
    [onSubmit],
  );
  const problem = error ?? failure;
  return (
    <form data-ui="stack" data-gap="md" data-align="stretch" aria-label={label} onSubmit={submit}>
      {children}
      {problem === undefined ? undefined : (
        <Callout tone="danger" live="assertive">
          {problem}
        </Callout>
      )}
      <Row>
        <Button type="submit" disabled={status === "sending"}>
          {submitLabel}
        </Button>
      </Row>
    </form>
  );
}
