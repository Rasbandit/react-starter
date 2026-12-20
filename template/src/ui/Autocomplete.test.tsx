import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { useState } from "react";
import { afterEach, expect, test } from "vitest";
import { Autocomplete } from "./Autocomplete";

afterEach(cleanup);

const items = ["Iron Sword", "Iron Shield", "Lantern", "Lantern"];

function Harness({ error }: { readonly error?: string }) {
  const [value, setValue] = useState("");
  return (
    <>
      <Autocomplete
        label="Item"
        name="item"
        options={items}
        value={value}
        onValueChange={setValue}
        description="Pick one or type your own."
        {...(error === undefined ? {} : { error })}
        required
      />
      <output>{value}</output>
    </>
  );
}

function type(text: string) {
  fireEvent.change(screen.getByRole("combobox", { name: "Item" }), { target: { value: text } });
}

/** jsdom does not show popovers, so the open list counts as hidden there. */
function suggestions() {
  return screen
    .queryAllByRole("option", { hidden: true })
    .filter((o) => o.getAttribute("hidden") === null)
    .map((o) => o.textContent);
}

test("suggests the options that match what is typed, each once", () => {
  render(<Harness />);
  type("lan");
  expect(suggestions()).toEqual(["Lantern"]);
  type("iron");
  expect(suggestions()).toEqual(["Iron Sword", "Iron Shield"]);
});

/** A fixed field's change handler: typing in it is all the test needs. */
function ignore() {
  return undefined;
}

test("a long catalog puts only the matching suggestions in the page", () => {
  const catalog = Array.from({ length: 500 }, (_, i) => `Item ${String(i)}`);
  render(
    <Autocomplete label="Item" name="item" options={catalog} value="" onValueChange={ignore} />,
  );
  type("Item 49");
  // Item 49 and Item 490 to 499; the other 489 would each be rendered and hidden on every key.
  expect(screen.queryAllByRole("option", { hidden: true })).toHaveLength(11);
});

test("keeps free text that matches nothing, and says so", () => {
  render(<Harness />);
  type("Rubber Duck");
  expect(suggestions()).toEqual([]);
  expect(screen.getByRole("status").textContent).toBe("Rubber Duck");
  expect(screen.getByText("No matching suggestions.")).toBeDefined();
});

test("fills in a chosen suggestion", () => {
  render(<Harness />);
  type("shi");
  fireEvent.click(screen.getByRole("option", { hidden: true, name: "Iron Shield" }));
  expect(screen.getByRole<HTMLInputElement>("combobox", { name: "Item" }).value).toBe(
    "Iron Shield",
  );
});

test("wires the description, the error and required to the input", () => {
  render(<Harness error="Not in the catalog." />);
  const input = screen.getByRole<HTMLInputElement>("combobox", { name: "Item" });
  expect(input.required).toBe(true);
  expect(input.name).toBe("item");
  expect(input.getAttribute("aria-invalid")).toBe("true");
  const described = String(input.getAttribute("aria-describedby"));
  for (const text of ["Pick one or type your own.", "Not in the catalog."]) {
    expect(described.split(" ")).toContain(screen.getByText(text).id);
  }
});
