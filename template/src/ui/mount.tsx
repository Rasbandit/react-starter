// Template-owned. Mounts a page: loads the base styles (ui-sdk's layer, the tokens, the reset) once, then renders
// into the page's #root. Each page entry (src/main.tsx, src/ui/gallery/main.tsx) calls it. A page that throws while
// rendering becomes the ErrorScreen, never a blank page.
import "./base.css";
import { StrictMode, type ReactNode } from "react";
import { createRoot } from "react-dom/client";
import { ErrorBoundary } from "./error-boundary";
import { ErrorScreen } from "./ErrorScreen";

interface MountOptions {
  /**
   * Gets every error the page did not handle: thrown while rendering, in an event handler, or by a promise. The one
   * place to send them to an error service, at most MOST_REPORTS for one visit to the page. The browser's console shows
   * them either way.
   */
  readonly onError?: (error: unknown) => Promise<void> | void;
}

// An app with an AppShell has its main landmark inside, so the screen that replaces it brings its own.
const alone = <ErrorScreen />;
const framed = <main>{alone}</main>;

/** An error service that cannot be reached fails for each report; without an end that is a request storm. */
const MOST_REPORTS = 20;

/** A request the app itself cancelled went as planned: no error to report. */
function isCancelled(error: unknown): boolean {
  return error instanceof DOMException && error.name === "AbortError";
}

export function mount(page: ReactNode, { onError }: MountOptions = {}): void {
  const root = document.querySelector("#root");
  if (root === null) {
    throw new Error("the page's HTML has no #root element");
  }
  let reports = 0;
  const report = (error: unknown): void => {
    if (reports >= MOST_REPORTS || isCancelled(error)) {
      return;
    }
    reports += 1;
    void (async () => {
      try {
        await onError?.(error);
      } catch (failure) {
        // Thrown on, it would come back here as a new error.
        console.error(failure);
      }
    })();
  };
  const reportRender = (error: unknown): void => {
    console.error(error);
    report(error);
  };
  globalThis.addEventListener("error", (event) => {
    report(event.error ?? event.message);
  });
  globalThis.addEventListener("unhandledrejection", (event) => {
    report(event.reason);
  });
  const screen = root.tagName === "MAIN" ? alone : framed;
  createRoot(root, { onCaughtError: reportRender, onUncaughtError: reportRender }).render(
    <StrictMode>
      <ErrorBoundary fallback={screen}>{page}</ErrorBoundary>
    </StrictMode>,
  );
}
