import { act, renderHook } from "@testing-library/react";
import { expect, test, vi } from "vitest";
import { useStored } from "./storage";

const readSize = (value: unknown) => (typeof value === "number" ? value : undefined);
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
