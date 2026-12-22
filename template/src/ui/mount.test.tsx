import { act, fireEvent, screen } from "@testing-library/react";
import { beforeEach, expect, test, vi } from "vitest";
import { mount } from "./mount";

function Broken(): never {
  throw new Error("no such order");
}

function Page() {
  return <p>All orders</p>;
}

const broken = <Broken />;
const page = <Page />;

beforeEach(() => {
  vi.spyOn(console, "error").mockReturnValue();
});

function open(rootTag: "div" | "main", ...args: Parameters<typeof mount>): void {
  const root = document.createElement(rootTag);
  root.id = "root";
  document.body.append(root);
  act(() => {
    mount(...args);
  });
}

test("shows the page", () => {
  open("main", page);
  expect(screen.getByText("All orders")).toBeDefined();
});

test("a page that throws while rendering becomes a screen that offers a reload, and is reported once", () => {
  const onError = vi.fn<(error: unknown) => void>();
  open("div", broken, { onError });
  expect(screen.getByRole("main").textContent).toContain("This page stopped working");
  expect(screen.getByRole("button", { name: "Reload" })).toBeDefined();
  expect(screen.getByRole("link", { name: "Go to the start page" }).getAttribute("href")).toBe("/");
  expect(onError.mock.calls.map(([error]) => String(error))).toEqual(["Error: no such order"]);
  expect(console.error).toHaveBeenCalled();
});

test("the screen adds no second main landmark to a page whose root is one", () => {
  open("main", broken);
  expect(screen.getAllByRole("main")).toHaveLength(1);
});

test("reports what an event handler throws and a promise nobody caught", () => {
  const onError = vi.fn<(error: unknown) => void>();
  open("main", page, { onError });
  const late = new Error("late");
  fireEvent(globalThis.window, new ErrorEvent("error", { error: late }));
  const rejected = new Event("unhandledrejection");
  fireEvent(globalThis.window, Object.assign(rejected, { reason: "offline" }));
  expect(onError.mock.calls.flat()).toEqual([late, "offline"]);
});

test("a cancelled request is no error; one that timed out is", () => {
  const onError = vi.fn<(error: unknown) => void>();
  open("main", page, { onError });
  const late = new DOMException("too slow", "TimeoutError");
  for (const reason of [new DOMException("cancelled", "AbortError"), late]) {
    fireEvent(globalThis.window, Object.assign(new Event("unhandledrejection"), { reason }));
    fireEvent(globalThis.window, new ErrorEvent("error", { error: reason }));
  }
  expect(onError.mock.calls.flat()).toEqual([late, late]);
});

test("a hook that throws is not reported to itself", () => {
  const onError = vi.fn<(error: unknown) => void>().mockImplementation(() => {
    throw new Error("the reporter is down");
  });
  open("main", broken, { onError });
  expect(onError).toHaveBeenCalledOnce();
  expect(screen.getByRole("button", { name: "Reload" })).toBeDefined();
});

test("a report that fails is not reported, and a storm of errors ends", async () => {
  const onError = vi
    .fn<(error: unknown) => Promise<void>>()
    .mockRejectedValue(new Error("the reporter is down"));
  open("main", broken, { onError });
  await vi.waitFor(() => {
    expect(console.error).toHaveBeenCalledWith(new Error("the reporter is down"));
  });
  expect(onError).toHaveBeenCalledOnce();
  for (let i = 0; i < 100; i += 1) {
    fireEvent(globalThis.window, new ErrorEvent("error", { error: i }));
  }
  expect(onError).toHaveBeenCalledTimes(20);
});

test("a page without a root says so", () => {
  expect(() => {
    mount(page);
  }).toThrow("no #root element");
});
