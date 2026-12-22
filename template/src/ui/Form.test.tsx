import { fireEvent, render, screen } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { Form } from "./Form";

test("submits once, waits for the answer, then takes the next one", async () => {
  const answers: (() => void)[] = [];
  const onSubmit = vi.fn<() => Promise<void>>().mockImplementation(
    () =>
      new Promise((resolve) => {
        answers.push(resolve);
      }),
  );
  render(
    <Form label="New order" submitLabel="Add order" onSubmit={onSubmit}>
      <label>
        Item <input name="item" />
      </label>
    </Form>,
  );
  const form = screen.getByRole("form", { name: "New order" });
  fireEvent.submit(form);
  fireEvent.submit(form);
  expect(onSubmit).toHaveBeenCalledOnce();
  const button = screen.getByRole("button", { name: "Add order" });
  expect(button.matches(":disabled")).toBe(true);
  answers[0]?.();
  await vi.waitFor(() => {
    expect(button.matches(":disabled")).toBe(false);
  });
  fireEvent.submit(form);
  expect(onSubmit).toHaveBeenCalledTimes(2);
});

test("says why the last try failed", () => {
  render(
    <Form
      label="New order"
      submitLabel="Add order"
      onSubmit={vi.fn<() => void>()}
      error="Sold out."
    >
      <p>fields</p>
    </Form>,
  );
  expect(screen.getByRole("alert").textContent).toBe("Sold out.");
});
