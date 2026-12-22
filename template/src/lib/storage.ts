// The only user of localStorage (docs/shared-modules.md). What it holds is a hint: a person can clear or edit it.
import { useCallback, useState } from "react";

function stored<T>(key: string, read: (value: unknown) => T | undefined): T | undefined {
  try {
    const raw = localStorage.getItem(key);
    return raw === null ? undefined : read(JSON.parse(raw));
  } catch {
    // Blocked storage, or text that is not JSON.
    return undefined;
  }
}

/**
 * A value this browser remembers. `read` checks what was stored and gives undefined when it is not usable; then, and
 * when the browser blocks storage, the page starts from `initial`. No secrets: any script on the page can read it.
 */
export function useStored<T>(
  key: string,
  initial: T,
  read: (value: unknown) => T | undefined,
): readonly [T, (next: T) => void] {
  const [value, setValue] = useState<T>(() => stored(key, read) ?? initial);
  const store = useCallback(
    (next: T) => {
      setValue(next);
      try {
        localStorage.setItem(key, JSON.stringify(next));
      } catch {
        // Blocked or full: it holds for this page only.
      }
    },
    [key],
  );
  return [value, store];
}
