import { useLayoutEffect, useRef, type ReactNode } from "react";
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

/**
 * Scrolls the nav row sideways to centre the current page's link when it is out of view (on a phone the row is
 * narrower than its links). Returns the link, so a re-render with the same one leaves the person's own scrolling be.
 */
function revealCurrent(nav: HTMLElement, shown: Element | null): Element | null {
  const current = nav.querySelector('[aria-current="page"]');
  if (current === null || current === shown) {
    return current;
  }
  const box = nav.getBoundingClientRect();
  const link = current.getBoundingClientRect();
  if (link.left < box.left || link.right > box.right) {
    nav.scrollLeft += link.left - box.left - (box.width - link.width) / 2;
  }
  return current;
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
  const navRef = useRef<HTMLElement>(null);
  const shown = useRef<Element | null>(null);
  // Before paint, so the row never shows at its start first; on every render, as the current page changes.
  useLayoutEffect(() => {
    if (navRef.current !== null) {
      shown.current = revealCurrent(navRef.current, shown.current);
    }
  });
  return (
    <div data-ui="shell">
      <header data-ui="shell-bar">
        <div data-ui="shell-brand">{brand}</div>
        <nav ref={navRef} data-ui="shell-nav" aria-label={navLabel}>
          {nav}
        </nav>
        {actions === undefined ? undefined : <div data-ui="shell-actions">{actions}</div>}
      </header>
      <main data-ui="shell-main">{children}</main>
      {footer === undefined ? undefined : <footer data-ui="shell-footer">{footer}</footer>}
    </div>
  );
}
