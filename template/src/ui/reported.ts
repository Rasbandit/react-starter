// Template-owned.
import { toError } from "./to-error";

/** Reports an error as the browser does for any handler, then hands it on as a rejection, which ui-sdk keeps. */
function fail(error: unknown): Promise<never> {
  reportError(error);
  return Promise.reject(toError(error));
}

/**
 * ui-sdk keeps what a press handler throws, or its promise rejects with, in its own state: a built app prints nothing and
 * onError (mount.tsx) hears nothing. An action wrapped in this reports it, once.
 */
export function reported(action: () => unknown): () => unknown {
  return () => {
    try {
      const result = action();
      return result instanceof Promise ? result.catch(fail) : result;
    } catch (error) {
      return fail(error);
    }
  };
}
