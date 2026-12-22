import { afterEach, expect, test, vi } from "vitest";
import { HttpError, request } from "./http";

afterEach(() => {
  vi.unstubAllGlobals();
});

function stubFetch(answer: Response) {
  const fetched = vi
    .fn<(path: string, init: RequestInit) => Promise<Response>>()
    .mockResolvedValue(answer);
  vi.stubGlobal("fetch", fetched);
  return fetched;
}

function readName(body: unknown): string {
  if (typeof body === "object" && body !== null && "name" in body) {
    return String(body.name);
  }
  throw new TypeError("not an order");
}

test("reads the answer with the caller's reader", async () => {
  const fetched = stubFetch(Response.json({ name: "Lamp" }));
  await expect(request("/api/orders/7", readName)).resolves.toBe("Lamp");
  expect(fetched.mock.calls[0]?.[0]).toBe("/api/orders/7");
  expect(fetched.mock.calls[0]?.[1]).toMatchObject({ method: "GET", body: null });
});

test("sends a value as JSON and a file as it is", async () => {
  const fetched = stubFetch(new Response(null, { status: 204 }));
  await request("/api/orders", String, { method: "POST", body: { ids: [1, 2] } });
  const sent = fetched.mock.calls[0]?.[1];
  expect(sent?.body).toBe('{"ids":[1,2]}');
  expect(new Headers(sent?.headers).get("content-type")).toBe("application/json");
  const file = new Blob(["x"]);
  await request("/api/files", String, { method: "PUT", body: file, headers: { "X-Name": "x" } });
  const upload = fetched.mock.calls[1]?.[1];
  expect(upload?.body).toBe(file);
  expect([...new Headers(upload?.headers)]).toEqual([["x-name", "x"]]);
});

test.each([
  ["the JSON error", Response.json({ error: "Sold out." }, { status: 409 }), "Sold out."],
  [
    "the message in an error object",
    Response.json({ error: { code: 7, message: "Closed." } }, { status: 409 }),
    "Closed.",
  ],
  [
    "the detail of a problem",
    Response.json({ type: "x", detail: "No stock." }, { status: 409 }),
    "No stock.",
  ],
  [
    "the status, not a proxy's page",
    new Response("<html>nginx/1.2</html>", {
      status: 502,
      statusText: "Bad Gateway",
      headers: { "Content-Type": "text/html" },
    }),
    "Bad Gateway",
  ],
  [
    "the text of a server that calls everything HTML",
    new Response("Sold out.", { status: 409, headers: { "Content-Type": "text/html" } }),
    "Sold out.",
  ],
  [
    "the message, not the status's name beside it",
    Response.json({ statusCode: 409, error: "Conflict", message: "Sold out." }, { status: 409 }),
    "Sold out.",
  ],
  ["plain text", new Response("too big", { status: 413 }), "too big"],
  ["the status", new Response(null, { status: 502, statusText: "Bad Gateway" }), "Bad Gateway"],
  ["the code when there is nothing else", new Response(null, { status: 500 }), "HTTP 500"],
])("an error carries its status and %s", async (_what, answer, message) => {
  stubFetch(answer);
  const failed = await request("/api/orders", String).catch((error: unknown) => error);
  expect(failed).toBeInstanceOf(HttpError);
  expect(failed).toMatchObject({ status: answer.status, message });
});

test("refuses an answer its reader does not know", async () => {
  stubFetch(Response.json(["surprise"]));
  await expect(request("/api/orders/7", readName)).rejects.toThrow("not an order");
});
