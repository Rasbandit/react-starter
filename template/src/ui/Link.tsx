import { createContext, useContext, type ReactNode } from "react";
import type { ButtonVariant } from "./Button";
import type { ControlSize } from "./scale";
import "./button.css";
import "./type.css";

/** What the app's router link receives: render an anchor with these attributes (react-router: `to={href}`). */
interface RouterLinkProps {
  readonly href: string;
  readonly children: ReactNode;
  readonly "data-ui": "link" | "button";
  readonly "data-variant"?: ButtonVariant;
  readonly "data-size"?: ControlSize;
  readonly "aria-current"?: "page";
}

/** Renders a same-site link with the app's router. */
export type RenderLink = (props: RouterLinkProps) => ReactNode;

const LinkRenderer = createContext<RenderLink | undefined>(undefined);

interface LinkProviderProps {
  /**
   * Renders the app's router link, declared once at module level, for example with react-router:
   * `const renderLink: RenderLink = ({ href, ...rest }) => <RouterLink to={href} {...rest} />;`
   */
  readonly render: RenderLink;
  readonly children: ReactNode;
}

/** Sends same-site links (an href starting with "/") through the app's client-side router. Wrap the app once. */
export function LinkProvider({ render, children }: LinkProviderProps) {
  return <LinkRenderer value={render}>{children}</LinkRenderer>;
}

interface LinkProps {
  readonly children: ReactNode;
  /** The text names the destination ("Pricing"), never "click here". */
  readonly href: string;
  /** "inline" sits in a line of text; a button variant makes it look like a Button (it still navigates). */
  readonly variant?: "inline" | ButtonVariant;
  /** The size of a button-looking link. */
  readonly size?: ControlSize;
  /** "page" marks the link to the page being shown (a nav bar's current item). */
  readonly current?: "page";
}

/** A link to a page or a place on one. Actions are Buttons, not links. */
export function Link({ children, href, variant = "inline", size = "md", current }: LinkProps) {
  const renderLink = useContext(LinkRenderer);
  const ui = variant === "inline" ? "link" : "button";
  const look = variant === "inline" ? undefined : variant;
  const scale = variant === "inline" ? undefined : size;
  if (renderLink !== undefined && href.startsWith("/") && !href.startsWith("//")) {
    return renderLink({
      href,
      children,
      "data-ui": ui,
      ...(look === undefined ? {} : { "data-variant": look, "data-size": size }),
      ...(current === undefined ? {} : { "aria-current": current }),
    });
  }
  return (
    <a href={href} data-ui={ui} data-variant={look} data-size={scale} aria-current={current}>
      {children}
    </a>
  );
}
