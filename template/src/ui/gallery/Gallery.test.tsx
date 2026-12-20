import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, test } from "vitest";
import { Gallery } from "./Gallery";

afterEach(cleanup);

test("shows each component group under its own heading", () => {
  render(<Gallery />);
  const groups = screen.getAllByRole("heading", { level: 2 }).map((h) => h.textContent);
  expect(groups).toEqual([
    "Heading, Text, Link",
    "Button, Dialog, Row",
    "Card, Badge, Tabs",
    "TextField, SelectField, Switch",
  ]);
});

test("labels every form control", () => {
  render(<Gallery />);
  for (const name of ["Name", "Email", "Message", "Email me updates"]) {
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
