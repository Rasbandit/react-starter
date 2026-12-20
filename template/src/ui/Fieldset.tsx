import type { ReactNode } from "react";
import { LegendSet, type LegendSetProps } from "./choices";

interface FieldsetProps extends LegendSetProps {
  readonly children: ReactNode;
}

/** Related fields under one name (an address, a set of options), which can be disabled together. */
export function Fieldset({ children, ...set }: FieldsetProps) {
  return <LegendSet {...set}>{() => children}</LegendSet>;
}
