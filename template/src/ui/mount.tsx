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
   * place to send them to an error service. The browser's console shows them either way.
   */
  readonly onError?: (error: unknown) => void;
}

// An app with an AppShell has its main landmark inside, so the screen that replaces it brings its own.
const alone = <ErrorScreen />;
const framed = <main>{alone}</main>;

export function mount(page: ReactNode, { onError }: MountOptions = {}): void {
  const root = document.querySelector("#root");
  if (root === null) {
    throw new Error("the page's HTML has no #root element");
  }
  const report = (error: unknown): void => {
    try {
      onError?.(error);
    } catch (failure) {
      // Thrown on, it would come back here as a new error, without end.
      console.error(failure);
    }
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
