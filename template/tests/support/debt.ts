// Template-owned. Browser debt of a page that `origin/main` already has (debt mode, README): debt.json's "pages" maps a
// path from tests/pages.ts to the checks it may fail for now. `fit` and `links`: true skips them; `axe` and `html` list
// the rule ids that are off; `lighthouse` lists the assertions that are off (scripts/lighthouse.sh). `just config-check`
// keeps the shape and refuses a page that is new.
import { existsSync, readFileSync } from "node:fs";

export interface PageDebt {
  readonly fit?: true;
  readonly links?: true;
  readonly axe?: readonly string[];
  readonly html?: readonly string[];
  readonly lighthouse?: readonly string[];
}

const FILE = new URL("../../debt.json", import.meta.url);
const PAGES: Readonly<Record<string, PageDebt>> = existsSync(FILE)
  ? ((JSON.parse(readFileSync(FILE, "utf8")) as { pages?: Record<string, PageDebt> }).pages ?? {})
  : {};

/** The debt of one page; none for a page debt.json does not list. */
export function pageDebt(path: string): PageDebt {
  return PAGES[path] ?? {};
}
