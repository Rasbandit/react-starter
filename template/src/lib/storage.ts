// The only user of localStorage (docs/shared-modules.md). What it holds is a hint: a person can clear or edit it.
import { useCallback, useState } from "react";

function stored<T>(key: string, initial: T, read: (value: unknown) => T | undefined): T {
  try {
    const raw = localStorage.getItem(key);
    const value = raw === null ? undefined : read(JSON.parse(raw));
    if (value !== undefined) {
      return value;
    }
  } catch {
    // Blocked storage, or text that is not JSON.
  }
  return initial;
}

/**
 * A value this browser remembers. `read` checks what was stored and gives undefined when it is not usable; then, and
 * when the browser blocks storage, the page starts from `initial`. Call it once per key and pass the value on: a second
 * caller does not hear of a change. No secrets: any script on the page can read it.
 */
export function useStored<T>(
  key: string,
  initial: T,
  read: (value: unknown) => T | undefined,
): readonly [T, (next: T) => void] {
  const [held, setHeld] = useState(() => ({ key, value: stored(key, initial, read) }));
  // Another key is another value: never show, or save, the last one's under it.
  const now = held.key === key ? held : { key, value: stored(key, initial, read) };
  if (now !== held) {
    setHeld(now);
  }
  const store = useCallback(
    (next: T) => {
      // A save that comes late, under the last key, is not this key's value.
      setHeld((last) => (last.key === key ? { key, value: next } : last));
      try {
        localStorage.setItem(key, JSON.stringify(next));
      } catch {
        // Blocked or full: it holds for this page only.
      }
    },
    [key],
  );
  return [now.value, store];
}
