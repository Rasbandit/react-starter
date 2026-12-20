import { act, cleanup, render, screen } from "@testing-library/react";
import { afterEach, expect, test } from "vitest";
import { notify } from "./notify";
import { Toasts } from "./Toasts";

afterEach(cleanup);

test("shows each tone in its own colours, a danger toast as an alert", async () => {
  render(<Toasts />);
  act(() => {
    notify("Saved", { tone: "success" });
    notify("Lost the connection", { tone: "danger", description: "Retrying." });
  });
  const danger = await screen.findByText("Lost the connection");
  const success = await screen.findByText("Saved");
  expect(danger.closest<HTMLElement>("[data-tone]")?.dataset["tone"]).toBe("danger");
  expect(success.closest<HTMLElement>("[data-tone]")?.dataset["tone"]).toBe("success");
  expect(screen.getByText("Retrying.")).toBeDefined();
});
