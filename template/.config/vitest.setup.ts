// Template-owned. Runs before every test file (vite.config.ts `test.setupFiles`). With `isolate: false` the files of one
// worker share a process and a DOM, which saves creating both for each file (most of a small suite's time). This puts
// back what they may leave behind, so no test or file sees another's state and their order cannot matter:
// - after each test, in jsdom: the page and its storage are empty, the address is the first one, no toast is waiting;
// - after each file: the app's modules load anew (packages in node_modules stay loaded), and the globals and browser
//   objects below get their own properties back, however the file replaced them.
// `just config-check` fails when `isolate: false` is set without this file.
import { afterAll, afterEach, vi } from "vitest";

type Owned = ReadonlyMap<PropertyKey, PropertyDescriptor>;

/** Test runners and React keep their own state in globals named like this. */
const RUNNER = /^(?:__|IS_REACT)/u;

function ownProperties(target: object): Owned {
  const keys = Reflect.ownKeys(target).filter(
    (key) => typeof key === "string" && !RUNNER.test(key),
  );
  return new Map(
    keys.flatMap((key) => {
      const found = Reflect.getOwnPropertyDescriptor(target, key);
      return found === undefined ? [] : [[key, found] as const];
    }),
  );
}

function isSame(a: PropertyDescriptor, b: PropertyDescriptor | undefined): boolean {
  return b !== undefined && Object.is(a.value, b.value) && a.get === b.get && a.set === b.set;
}

function restore(target: object, before: Owned): void {
  const now = ownProperties(target);
  for (const key of now.keys()) {
    if (!before.has(key)) {
      Reflect.deleteProperty(target, key);
    }
  }
  for (const [key, descriptor] of before) {
    if (!isSame(descriptor, now.get(key))) {
      Reflect.defineProperty(target, key, descriptor);
    }
  }
}

const browser =
  typeof document === "undefined"
    ? []
    : [navigator, document, Element.prototype, HTMLElement.prototype];
const targets = [globalThis, ...browser];
const before = targets.map((target) => [target, ownProperties(target)] as const);
const page = typeof document === "undefined" ? undefined : await import("./vitest.page");

afterEach(() => {
  page?.reset();
});

afterAll(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
  for (const [target, owned] of before) {
    restore(target, owned);
  }
  vi.resetModules();
});
