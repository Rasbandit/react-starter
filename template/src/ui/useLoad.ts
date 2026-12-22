// Template-owned. Loads what a page shows. LoadView shows the result: loading, failed, empty or there.
import { useCallback, useEffect, useLayoutEffect, useRef, useState } from "react";
import { toError } from "./to-error";

export interface Load<T> {
  /** The last answer for this key; it stays while a reload runs or fails. */
  readonly data: T | undefined;
  /** Why the last try failed. */
  readonly error: Error | undefined;
  readonly reload: () => void;
}

interface Held<T> {
  readonly key: string;
  readonly data?: T;
  readonly error?: Error;
}

/**
 * Runs `load` when the page shows, when `key` changes and on `reload()`. `key` names what is loaded, everything `load`
 * depends on included ("/api/orders/7"). An answer for an earlier key, or asked for before a reload, is dropped; pass
 * `signal` to the request and it is cancelled too. Many items are one request with a list of ids, not one each. The
 * answer is never undefined, which means "still loading"; "nothing" is null or an empty list.
 */
export function useLoad<T extends object | string | number | boolean | null>(
  key: string,
  load: (signal: AbortSignal) => Promise<T>,
): Load<T> {
  const [held, setHeld] = useState<Held<T>>({ key });
  const running = useRef<AbortController>(undefined);
  const latest = useRef(load);
  // Declared before the loading effect, so that one runs this render's `load`.
  useLayoutEffect(() => {
    latest.current = load;
  });
  const reload = useCallback(() => {
    running.current?.abort();
    const abort = new AbortController();
    running.current = abort;
    const settle = (next: (now: Held<T>) => Held<T>): void => {
      if (!abort.signal.aborted) {
        setHeld((now) => next(now.key === key ? now : { key }));
      }
    };
    void (async () => {
      try {
        const data = await latest.current(abort.signal);
        settle(() => ({ key, data }));
      } catch (error) {
        settle((now) => ({ ...now, error: toError(error) }));
      }
    })();
  }, [key]);
  useEffect(() => {
    reload();
    return () => {
      running.current?.abort();
    };
  }, [reload]);
  const now: Held<T> = held.key === key ? held : { key };
  return { data: now.data, error: now.error, reload };
}
