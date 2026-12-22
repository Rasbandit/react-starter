import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, expect, test, vi } from "vitest";
import { Button } from "./Button";
import { Menu } from "./Menu";

// jsdom has no layout, so no scrollIntoView; an open menu scrolls its highlighted item into view.
Element.prototype.scrollIntoView = vi.fn<() => void>();

const heard = vi.fn<(message: unknown) => void>();

function hear(event: ErrorEvent): void {
  event.preventDefault();
  heard(event.error);
}

beforeEach(() => {
  heard.mockClear();
  globalThis.addEventListener("error", hear);
});
afterEach(() => {
  globalThis.removeEventListener("error", hear);
});

const broken = new Error("no such order");
const actions = [
  [
    "throws",
    () => {
      throw broken;
    },
  ],
  ["rejects", () => Promise.reject(broken)],
] as const;
const menus = actions.map(([how, onSelect]) => ({ how, items: [{ label: "Cancel", onSelect }] }));

test.each(actions)("a button whose action %s reports it once", async (_how, action) => {
  render(<Button onClick={action}>Add</Button>);
  fireEvent.click(screen.getByRole("button", { name: "Add" }));
  await vi.waitFor(() => {
    expect(heard).toHaveBeenCalledWith(broken);
  });
  expect(heard).toHaveBeenCalledOnce();
});

test.each(menus)("a menu item whose action $how reports it once", async ({ items }) => {
  render(<Menu trigger="Order" items={items} />);
  fireEvent.click(screen.getByRole("button", { name: "Order" }));
  fireEvent.click(await screen.findByRole("menuitem", { name: "Cancel", hidden: true }));
  await vi.waitFor(() => {
    expect(heard).toHaveBeenCalledWith(broken);
  });
  expect(heard).toHaveBeenCalledOnce();
});
