import { cleanup, fireEvent, render, screen, within } from "@testing-library/react";
import { afterEach, expect, test } from "vitest";
import { Gallery } from "./Gallery";

afterEach(cleanup);

test("shows each component group under its own heading", () => {
  render(<Gallery />);
  const groups = screen.getAllByRole("heading", { level: 2 }).map((h) => h.textContent);
  expect(groups).toEqual([
    "Heading, Text, Link, Code",
    "Button, Dialog, Menu, Row, Toasts",
    "Card, Badge, Tabs, Section",
    "Card with actions",
    "Callout, Progress, Spinner",
    "LoadView, ErrorScreen",
    "This page stopped working",
    "Table, List, Disclosure",
    "TextField, NumberField, SelectField, Autocomplete, FileField, Switch",
    "Form",
    "Checkbox, CheckboxGroup, RadioGroup, SegmentedControl, Slider, Fieldset",
  ]);
});

test("labels every form control", () => {
  render(<Gallery />);
  for (const name of [
    "Name",
    "Email",
    "Password",
    "Search games",
    "Message",
    "Players",
    "Email me updates",
    "Keep a spoiler log",
    "Hint cost",
  ]) {
    expect(screen.getByLabelText(name)).toBeDefined();
  }
});

test("shows a server error on its field", () => {
  render(<Gallery />);
  expect(screen.getByText("This address is already registered.")).toBeDefined();
});

test("switches tab panels", () => {
  render(<Gallery />);
  fireEvent.click(screen.getByRole("tab", { name: "Billing" }));
  expect(screen.getByRole("tabpanel").textContent).toBe("Billing settings.");
});

test("frames the page with banner, nav and main landmarks, the current page marked", () => {
  render(<Gallery />);
  // The page's own header follows; Testing Library reads that one as a banner too, browsers do not (it is in a section).
  const [bar] = screen.getAllByRole("banner");
  expect(bar?.textContent).toContain("Gallery");
  expect(screen.getByRole("main")).toBeDefined();
  const nav = screen.getByRole("navigation", { name: "Gallery sections" });
  expect(within(nav).getByRole("link", { name: "Menus" }).getAttribute("aria-current")).toBe(
    "page",
  );
  expect(within(nav).getByRole("link", { name: "Data" }).getAttribute("aria-current")).toBeNull();
});

test("sends same-site links through the app's router and leaves the rest alone", () => {
  render(<Gallery />);
  const routed = screen.getByRole("link", { name: "Primary link" });
  expect(routed.dataset["router"]).toBe("sample");
  expect(routed.getAttribute("href")).toBe("/gallery.html");
  expect(
    screen.getByRole("link", { name: "link to the buttons" }).dataset["router"],
  ).toBeUndefined();
});

test("opens a dialog from the page's own state", async () => {
  render(<Gallery />);
  // jsdom does not show popovers, so the open dialog counts as hidden there.
  expect(screen.queryByRole("dialog", { hidden: true })).toBeNull();
  fireEvent.click(screen.getByRole("button", { name: "Open from state" }));
  const dialog = await screen.findByRole("dialog", { hidden: true });
  expect(dialog.textContent).toContain("Opened by the page");
});

test("names a symbol-only button by its label", () => {
  render(<Gallery />);
  expect(screen.getByRole("button", { name: "Close the panel" }).textContent).toBe("×");
});

test("shows a toast when notified", async () => {
  render(<Gallery />);
  fireEvent.click(screen.getByRole("button", { name: "Show a toast" }));
  expect(await screen.findByText("Settings saved")).toBeDefined();
});

/** Whether an element with this role holds this text. */
function says(role: string, text: string): boolean {
  return screen.getAllByRole(role).some((el) => el.textContent.includes(text));
}

test("announces callouts by how urgent they are", () => {
  render(<Gallery />);
  expect(says("alert", "The link has expired.")).toBe(true);
  expect(says("status", "The room is ready.")).toBe(true);
  expect(says("note", "The host can still change the options.")).toBe(true);
});

test("reads progress as a count of things done", () => {
  render(<Gallery />);
  const bar = screen.getByRole("progressbar", { name: "Checks found" });
  expect(bar.getAttribute("aria-valuetext")).toBe("12 of 48");
});

test("heads each table row with its first cell", () => {
  render(<Gallery />);
  const table = screen.getByRole("table", { name: "Players" });
  expect(within(table).getByRole("rowheader", { name: "Ada" })).toBeDefined();
  expect(within(table).getByRole("columnheader", { name: "Checks" })).toBeDefined();
});

test("unfolds a disclosure on press", () => {
  render(<Gallery />);
  expect(screen.queryByText("Folded content shows when the button is pressed.")).toBeNull();
  fireEvent.click(screen.getByRole("button", { name: "More options" }));
  expect(screen.getByText("Folded content shows when the button is pressed.")).toBeDefined();
});

test("checks a checkbox and picks a radio", () => {
  render(<Gallery />);
  const spoiler = screen.getByRole("checkbox", { name: "Keep a spoiler log" });
  fireEvent.click(spoiler);
  expect(spoiler.getAttribute("aria-checked")).toBe("true");
  const list = screen.getByRole("radio", { name: "Only games from a list" });
  fireEvent.click(list);
  expect(list.getAttribute("aria-checked")).toBe("true");
});

test("names choice groups by their legend", () => {
  render(<Gallery />);
  expect(screen.getByRole("radiogroup", { name: "Which games" })).toBeDefined();
  expect(screen.getByRole("group", { name: "Games players may pick" })).toBeDefined();
  expect(screen.getByRole("radiogroup", { name: "Which rooms" })).toBeDefined();
});

test("disables every control in a disabled fieldset", () => {
  render(<Gallery />);
  const locked = screen.getByRole("group", { name: "Locked options" });
  expect(within(locked).getByLabelText("Seed name").matches(":disabled")).toBe(true);
});

test("shows and hides a password", () => {
  render(<Gallery />);
  const password = screen.getByLabelText("Password");
  expect(password.getAttribute("type")).toBe("password");
  fireEvent.click(screen.getByRole("button", { name: "Show password" }));
  expect(password.getAttribute("type")).toBe("text");
});
