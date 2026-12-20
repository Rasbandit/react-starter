import type { ReactNode } from "react";
import "./shell.css";

interface AppShellProps {
  /** The page content: Sections. It fills the main landmark. */
  readonly children: ReactNode;
  /** The app's name, usually a Link home. */
  readonly brand: ReactNode;
  /** Links to the app's pages; mark the one being shown with `current="page"`. */
  readonly nav: ReactNode;
  /** Names the nav landmark for screen readers. */
  readonly navLabel?: string;
  /** Controls at the end of the top bar (an account menu, a sign-in link). */
  readonly actions?: ReactNode;
  /** Fine print under the page (a version, a notice). */
  readonly footer?: ReactNode;
}

/** The frame of an app with several pages: a top bar (brand, nav, actions; on phones the nav scrolls on its own row), the main content and a footer. */
export function AppShell({
  children,
  brand,
  nav,
  navLabel = "Main",
  actions,
  footer,
}: AppShellProps) {
  return (
    <div data-ui="shell">
      <header data-ui="shell-bar">
        <div data-ui="shell-brand">{brand}</div>
        <nav data-ui="shell-nav" aria-label={navLabel}>
          {nav}
        </nav>
        {actions === undefined ? undefined : <div data-ui="shell-actions">{actions}</div>}
      </header>
      <main data-ui="shell-main">{children}</main>
      {footer === undefined ? undefined : <footer data-ui="shell-footer">{footer}</footer>}
    </div>
  );
}
