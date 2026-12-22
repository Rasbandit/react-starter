// Template-owned. The jsdom half of vitest.setup.ts (tests in the node environment never load it).
import { cleanup, configure, getConfig } from "@testing-library/react";
import { toast } from "@ui-sdk/react/toast";

const { getElementError } = getConfig();
const start = location.href;

// While `findBy*` and `waitFor` poll, every try that finds nothing throws, and Testing Library prints the whole page into
// each of those errors only to drop it. This prints it once, in the error a test fails with: when polling gives up,
// Testing Library asks for that error again with this flag off.
configure({
  getElementError(message, container) {
    if (Reflect.get(getConfig(), "_disableExpensiveErrorDiagnostics") !== true) {
      return getElementError(message, container);
    }
    const error = new Error(message ?? "");
    error.name = "TestingLibraryElementError";
    return error;
  },
});

/** Empties the page: what is rendered, toasts, storage, the address, and what code put on the page itself. */
export function reset(): void {
  cleanup();
  toast.dismiss();
  document.head.replaceChildren();
  document.body.replaceChildren();
  for (const element of [document.documentElement, document.body]) {
    for (const name of element.getAttributeNames()) {
      element.removeAttribute(name);
    }
  }
  localStorage.clear();
  sessionStorage.clear();
  history.replaceState(null, "", start);
}
