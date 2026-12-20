// Template-owned. Mounts a page: loads the base styles (ui-sdk's layer, the tokens, the reset) once, then renders
// into the page's #root. Each page entry (src/main.tsx, src/ui/gallery/main.tsx) calls it.
import "./base.css";
import { StrictMode, type ReactNode } from "react";
import { createRoot } from "react-dom/client";

export function mount(page: ReactNode): void {
  const root = document.querySelector("#root");
  if (root === null) {
    throw new Error("the page's HTML has no #root element");
  }
  createRoot(root).render(<StrictMode>{page}</StrictMode>);
}
