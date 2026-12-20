import {
  Progress as Base,
  ProgressIndicator,
  ProgressLabel,
  ProgressTrack,
  ProgressValue,
} from "@ui-sdk/react/progress";
import { useCallback } from "react";
import "./progress.css";

interface ProgressProps {
  /** Names the task ("Checks found"). */
  readonly label: string;
  /** How far the task has come, from 0 to max; null while under way but how far is unknown. */
  readonly value: number | null;
  readonly max?: number;
  /** "count" reads "3 of 12" (things done); "percent" reads "25%". */
  readonly display?: "count" | "percent";
}

/** How far a task or a goal has come: a bar with its label and value. */
export function Progress({ label, value, max = 100, display = "percent" }: ProgressProps) {
  const count = useCallback((current: number) => `${current} of ${max}`, [max]);
  const countLabel = useCallback(
    (current: number | null) => (current === null ? "under way" : count(current)),
    [count],
  );
  return (
    <Base
      data-ui="progress"
      value={value}
      max={max}
      {...(display === "count"
        ? { format: count, getValueLabel: countLabel }
        : { format: { style: "percent" } })}
    >
      <ProgressLabel data-ui="progress-label">{label}</ProgressLabel>
      <ProgressValue data-ui="progress-value" />
      <ProgressTrack data-ui="progress-track">
        <ProgressIndicator data-ui="progress-indicator" />
      </ProgressTrack>
    </Base>
  );
}
