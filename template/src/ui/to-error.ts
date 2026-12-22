// Template-owned. JavaScript can throw anything; a message on the page needs an Error.
export function toError(thrown: unknown): Error {
  return thrown instanceof Error ? thrown : new Error(String(thrown));
}
