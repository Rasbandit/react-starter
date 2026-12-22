// Template-owned. Browser debt of a page that `origin/main` already has (debt mode, README): debt.json's "pages" maps a
// path from tests/pages.ts to the checks it may fail for now. `fit` and `links`: true skips them; `axe` and `html` list
// the rule ids that are off; `lighthouse` lists the assertions that are off (scripts/lighthouse.sh). `just config-check`
// keeps the shape and refuses a page that is new.
import debt from "../../debt.json" with { type: "json" };

export interface PageDebt {
  readonly fit?: boolean;
  readonly links?: boolean;
  readonly axe?: readonly string[];
  readonly html?: readonly string[];
  readonly lighthouse?: readonly string[];
}

const FILE: { readonly pages?: Readonly<Record<string, PageDebt>>; readonly theme?: string } = debt;

/** An app from before the dark theme says so in debt.json's "theme" (scripts/theme-check.sh); it is checked in light. */
export const IS_LIGHT_ONLY = FILE.theme !== undefined;

/** The debt of one page; none for a page debt.json does not list. */
export function pageDebt(path: string): PageDebt {
  return FILE.pages?.[path] ?? {};
}
