import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, test, vi } from "vitest";
import { LinkProvider, type RenderLink } from "./Link";
import { Menu } from "./Menu";

afterEach(cleanup);

// jsdom has no layout, so no scrollIntoView; an open menu scrolls its highlighted item into view.
Element.prototype.scrollIntoView = vi.fn<() => void>();

const renderRouted: RenderLink = (props) => (
  <a href={props.href} data-ui={props["data-ui"]} data-router="test">
    {props.children}
  </a>
);

// jsdom does not show popovers, so what is in an open menu counts as hidden there.
const item = (name: string) => screen.findByRole("menuitem", { name, hidden: true });

const places = [
  { label: "Rooms", href: "/rooms" },
  { label: "Docs", href: "https://example.com/docs" },
];

const logOut = vi.fn<() => void>();
const actions = [{ label: "Log out", onSelect: logOut }];

function open(): void {
  fireEvent.click(screen.getByRole("button", { name: "Ada" }));
}

test("runs an item's action", async () => {
  render(<Menu trigger="Ada" items={actions} />);
  expect(screen.queryByRole("menuitem", { hidden: true })).toBeNull();
  open();
  fireEvent.click(await item("Log out"));
  expect(logOut).toHaveBeenCalledOnce();
});

test("renders an href item as a link, through the app's router for a same-site one", async () => {
  render(
    <LinkProvider render={renderRouted}>
      <Menu trigger="Ada" heading="Ada Lovelace" items={places} />
    </LinkProvider>,
  );
  open();
  const rooms = await item("Rooms");
  expect(rooms.getAttribute("href")).toBe("/rooms");
  expect(rooms.dataset["router"]).toBe("test");
  const docs = await item("Docs");
  expect(docs.getAttribute("href")).toBe("https://example.com/docs");
  expect(docs.dataset["router"]).toBeUndefined();
  expect(screen.getByRole("group", { name: "Ada Lovelace", hidden: true })).toBeDefined();
});
