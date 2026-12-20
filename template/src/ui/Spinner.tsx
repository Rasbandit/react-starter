import "./progress.css";

/**
 * A small turning ring beside text that says what is happening ("Generating the world..."). Decorative: the text
 * carries the meaning, so screen readers skip the ring. Where motion is reduced it holds still.
 */
export function Spinner() {
  return <span data-ui="spinner" aria-hidden="true" />;
}
