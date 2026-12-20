import {
  Slider as Base,
  SliderControl,
  SliderIndicator,
  SliderThumb,
  SliderTrack,
  SliderValue,
} from "@ui-sdk/react/slider";
import { useCallback } from "react";
import { FieldFrame, type FieldFrameProps } from "./field-frame";
import "./slider.css";

interface SliderProps extends FieldFrameProps {
  readonly min: number;
  readonly max: number;
  readonly step?: number;
  readonly defaultValue?: number;
  /** With onValueChange, the slider is controlled. */
  readonly value?: number;
  /** Runs on every step of a drag or a key. */
  readonly onValueChange?: (value: number) => void;
  /** How the value reads, shown and to screen readers: `{ style: "unit", unit: "percent" }`. */
  readonly format?: Intl.NumberFormatOptions;
  readonly disabled?: boolean;
}

/** A number picked by dragging along a range, its value shown beside the label. Arrow keys step it. */
export function Slider({
  label,
  labelVisibility,
  name,
  description,
  error,
  onValueChange,
  ...control
}: SliderProps) {
  const change = useCallback(
    (value: number | readonly number[]) => {
      if (onValueChange !== undefined && typeof value === "number") {
        onValueChange(value);
      }
    },
    [onValueChange],
  );
  return (
    <FieldFrame
      label={label}
      labelVisibility={labelVisibility}
      name={name}
      description={description}
      error={error}
    >
      <Base data-ui="slider" onValueChange={change} {...control}>
        <SliderValue data-ui="slider-value" />
        <SliderControl data-ui="slider-control">
          <SliderTrack data-ui="slider-track">
            <SliderIndicator data-ui="slider-indicator" />
            <SliderThumb data-ui="slider-thumb" />
          </SliderTrack>
        </SliderControl>
      </Base>
    </FieldFrame>
  );
}
