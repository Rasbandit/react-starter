import { act, fireEvent, render, screen } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { LoadView } from "./LoadView";
import { useLoad } from "./useLoad";

type Orders = readonly string[];
type Answer = (signal: AbortSignal) => Promise<Orders>;

const two: Answer = () => Promise.resolve(["Lamp", "Rope"]);
const none: Answer = () => Promise.resolve([]);

function listed(orders: Orders) {
  return <p>{orders.join(", ")}</p>;
}

function OrderList({ shop, answer }: { readonly shop: string; readonly answer: Answer }) {
  const orders = useLoad(shop, answer);
  return (
    <>
      <button type="button" onClick={orders.reload}>
        Refresh
      </button>
      <LoadView load={orders} what="orders" empty="No orders yet.">
        {listed}
      </LoadView>
    </>
  );
}

test("says what loads, then shows it", async () => {
  render(<OrderList shop="a" answer={two} />);
  expect(screen.getByText("Loading orders...")).toBeDefined();
  expect(await screen.findByText("Lamp, Rope")).toBeDefined();
  expect(screen.queryByText("Loading orders...")).toBeNull();
});

test("says so when there is nothing", async () => {
  render(<OrderList shop="a" answer={none} />);
  expect(await screen.findByText("No orders yet.")).toBeDefined();
});

test("a failed load says why and loads again on request", async () => {
  const answer = vi
    .fn<Answer>()
    .mockRejectedValueOnce(new Error("The shop is closed."))
    .mockResolvedValueOnce(["Lamp"]);
  render(<OrderList shop="a" answer={answer} />);
  const problem = await screen.findByRole("alert");
  expect(problem.textContent).toContain("Could not load orders.");
  expect(problem.textContent).toContain("The shop is closed.");
  fireEvent.click(screen.getByRole("button", { name: "Try again" }));
  expect(await screen.findByText("Lamp")).toBeDefined();
  expect(screen.queryByRole("alert")).toBeNull();
});

test("a reload that fails keeps the last answer on the page", async () => {
  const answer = vi.fn<Answer>().mockResolvedValueOnce(["Lamp"]).mockRejectedValueOnce("offline");
  render(<OrderList shop="a" answer={answer} />);
  await screen.findByText("Lamp");
  fireEvent.click(screen.getByRole("button", { name: "Refresh" }));
  expect((await screen.findByRole("alert")).textContent).toContain("offline");
  expect(screen.getByText("Lamp")).toBeDefined();
});

test("a slow answer for what was shown before is dropped, and its request aborted", async () => {
  const asked: { signal: AbortSignal; resolve: (orders: Orders) => void }[] = [];
  const answer = vi.fn<Answer>().mockImplementation(
    (signal) =>
      new Promise((resolve) => {
        asked.push({ signal, resolve });
      }),
  );
  const { rerender } = render(<OrderList shop="a" answer={answer} />);
  rerender(<OrderList shop="b" answer={answer} />);
  expect(asked.map(({ signal }) => signal.aborted)).toEqual([true, false]);
  await act(async () => {
    asked[1]?.resolve(["from b"]);
    asked[0]?.resolve(["from a"]);
    await Promise.resolve();
  });
  expect(await screen.findByText("from b")).toBeDefined();
  expect(screen.queryByText("from a")).toBeNull();
});
