import { act, renderHook } from "@testing-library/react";
import { afterEach, expect, test, vi } from "vitest";
import { useStored } from "./storage";

afterEach(() => {
  vi.restoreAllMocks();
});

const readSize = (value: unknown) => (typeof value === "number" ? value : undefined);
const readPlan = (value: unknown) => (value === null ? null : undefined);
const stored = () => renderHook(() => useStored("size", 1, readSize));

test("keeps a value in this browser", () => {
  const first = stored();
  expect(first.result.current[0]).toBe(1);
  act(() => {
    first.result.current[1](3);
  });
  expect(first.result.current[0]).toBe(3);
  expect(stored().result.current[0]).toBe(3);
});

test.each([
  ["not JSON", "{"],
  ["another kind of value", '"wide"'],
])("starts over when what is stored is %s", (_what, raw) => {
  localStorage.setItem("size", raw);
  expect(stored().result.current[0]).toBe(1);
});

test("keeps the value for this page when the browser blocks storage", () => {
  vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
    throw new Error("blocked");
  });
  const { result } = stored();
  act(() => {
    result.current[1](5);
  });
  expect(result.current[0]).toBe(5);
});

test("another key has its own value, never the last one's", () => {
  localStorage.setItem("b", "7");
  const { result, rerender } = renderHook(({ key }) => useStored(key, 1, readSize), {
    initialProps: { key: "a" },
  });
  act(() => {
    result.current[1](3);
  });
  rerender({ key: "b" });
  expect(result.current[0]).toBe(7);
  expect(localStorage.getItem("b")).toBe("7");
});

test("a late save under the last key leaves this key's value alone when storage is blocked", () => {
  vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
    throw new Error("blocked");
  });
  const { result, rerender } = renderHook(({ key }) => useStored(key, 1, readSize), {
    initialProps: { key: "a" },
  });
  const saveLast = result.current[1];
  rerender({ key: "b" });
  act(() => {
    result.current[1](5);
  });
  act(() => {
    saveLast(3);
  });
  expect(result.current[0]).toBe(5);
});

test("remembers null, which is not the same as nothing stored", () => {
  localStorage.setItem("plan", "null");
  const { result } = renderHook(() => useStored<string | null>("plan", "basic", readPlan));
  expect(result.current[0]).toBeNull();
});
