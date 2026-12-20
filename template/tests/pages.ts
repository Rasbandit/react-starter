// Project-owned: every page the browser checks visit (`just browser`). Add each new page here.
import type { PageCheck } from "./support/fit";

export const PAGES: readonly PageCheck[] = [
  { path: "/", box: "[data-fit]" },
  { path: "/gallery.html", box: "[data-fit]" },
];
