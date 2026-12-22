import type { ReactNode } from "react";
import { Button } from "./Button";
import { Callout } from "./Callout";
import { Row } from "./Row";
import { Spinner } from "./Spinner";
import { Text } from "./Text";
import type { Load } from "./useLoad";

interface LoadViewProps<T> {
  readonly load: Load<T>;
  /** What loads, in words ("orders"): "Loading orders...", "Could not load orders." */
  readonly what: string;
  /** Shown instead of an empty list ("No orders yet."): says what would be here, or how to add the first. */
  readonly empty?: string;
  /** Shows the answer. */
  readonly children: (data: T) => ReactNode;
}

function isNothing(data: unknown): boolean {
  return Array.isArray(data) && data.length === 0;
}

/** What a page loads (`useLoad`) in every state: on its way, failed with a way to try again, empty, or there. */
export function LoadView<T>({ load, what, empty, children }: LoadViewProps<T>) {
  const { data, error, reload } = load;
  if (data === undefined && error === undefined) {
    return (
      <Row>
        <Spinner />
        <Text variant="muted" as="span">{`Loading ${what}...`}</Text>
      </Row>
    );
  }
  const isEmpty = empty !== undefined && isNothing(data);
  return (
    <>
      {error === undefined ? undefined : (
        <Callout tone="danger" title={`Could not load ${what}.`} live="assertive">
          {error.message}
          <Row>
            <Button variant="outline" size="sm" onClick={reload}>
              Try again
            </Button>
          </Row>
        </Callout>
      )}
      {isEmpty ? <Text variant="muted">{empty}</Text> : undefined}
      {data === undefined || isEmpty ? undefined : children(data)}
    </>
  );
}
