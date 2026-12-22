// Template-owned. Runs before every test file (vite.config.ts `test.setupFiles`). With `isolate: false` the files of one
// worker share a process and a DOM, which saves creating both for each file (most of a small suite's time). This puts
// back what they may leave behind, so no test or file sees another's state and their order cannot matter:
// - after each test, in jsdom: the page and its storage are empty, the address is the first one, no toast is waiting;
// - after each file: the app's modules load anew (packages in node_modules stay loaded), and the globals, the browser's
//   and the language's classes (their statics and prototypes) and Testing Library's settings are as before, however the
//   file replaced them. Vitest itself drops spies, `vi.mock` and `vi.setConfig`.
// It cannot take back a listener left on `window` or `document`, or a timer still running (a package may own those):
// remove them in the test that made them.
// `just config-check` fails when `isolate: false` is set without this file.
import { afterAll, afterEach, vi } from "vitest";

type Owned = ReadonlyMap<PropertyKey, PropertyDescriptor>;

/** Test runners and React keep their own state in properties named like this. */
const RUNNER = /^(?:__|_react|IS_REACT)/u;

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

const inPage = typeof document !== "undefined";

/**
 * What each global of the page holds. Vitest puts jsdom's globals behind a getter and a setter over one store, so
 * assigning one (`window.innerWidth = 320`) changes no descriptor. Outside a page the getters are Node's own, which may
 * warn when read.
 */
function pageValues(): ReadonlyMap<PropertyKey, unknown> {
  const settable = [...ownProperties(globalThis)].filter(([, found]) => found.set !== undefined);
  return new Map(inPage ? settable.map(([key]) => [key, Reflect.get(globalThis, key)]) : []);
}

/** Every class and function that is a global, with its prototype, and the plain objects tests stub parts of. */
function sharedObjects(values: ReadonlyMap<PropertyKey, unknown>): ReadonlySet<object> {
  const globals = [...ownProperties(globalThis).values()].map((found): unknown => found.value);
  const classes = [...globals, ...values.values()].filter((value) => typeof value === "function");
  const prototypes = classes
    .map((value): unknown => Reflect.get(value, "prototype"))
    .filter((value) => typeof value === "object" && value !== null);
  const page = inPage ? [navigator, document] : [];
  return new Set<object>([globalThis, Math, JSON, console, ...page, ...classes, ...prototypes]);
}

const values = pageValues();
const before = [...sharedObjects(values)].map((target) => [target, ownProperties(target)] as const);
const page = inPage ? await import("./vitest.page") : undefined;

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
  for (const [key, value] of values) {
    if (!Object.is(Reflect.get(globalThis, key), value)) {
      Reflect.set(globalThis, key, value);
    }
  }
  page?.leave();
  vi.resetModules();
});
