// The only caller of fetch (docs/shared-modules.md): every request to a server goes through request().

/** An answer that is an error: its status, and what the server said about it. */
export class HttpError extends Error {
  readonly status: number;

  constructor(status: number, message: string) {
    super(message);
    this.name = "HttpError";
    this.status = status;
  }
}

interface RequestOptions {
  readonly method?: "GET" | "POST" | "PUT" | "PATCH" | "DELETE";
  /** A file or a form goes as it is; anything else as JSON. */
  readonly body?: unknown;
  readonly headers?: Readonly<Record<string, string>>;
  /** Cancels the request (`useLoad` passes one). */
  readonly signal?: AbortSignal;
}

/** The body as JSON, as text when it is not JSON, or undefined when there is none. */
function parsed(text: string): unknown {
  if (text === "") {
    return undefined;
  }
  try {
    const value: unknown = JSON.parse(text);
    return value;
  } catch {
    return text;
  }
}

/** A page (a proxy's "502 Bad Gateway"), not for people to read. By its text: many servers call plain text HTML too. */
const PAGE = /^\s*<[!?a-z]/iu;

/** The reason in an error's body: text, or the first of these names that holds one ("error" may only name the status). */
function said(body: unknown): string | undefined {
  if (typeof body === "string") {
    return body.trim() === "" || PAGE.test(body) ? undefined : body;
  }
  if (typeof body !== "object" || body === null) {
    return undefined;
  }
  return ["message", "detail", "error", "title"]
    .map((name) => said(Reflect.get(body, name)))
    .find((reason) => reason !== undefined);
}

/** What the server said went wrong, or the status. */
function reasonOf(answer: Response, body: unknown): string {
  const status = answer.statusText === "" ? `HTTP ${answer.status}` : answer.statusText;
  return said(body) ?? status;
}

/**
 * Asks the server and reads its answer. `read` turns the parsed body (`unknown`) into the type the app uses, or throws
 * when it is something else, so a changed API fails here and not in a component. Throws an HttpError for an error
 * status. Never call it once per item: ask for the whole list in one request (`/api/orders?ids=1,2,3`).
 */
export async function request<T>(
  path: string,
  read: (body: unknown) => T,
  { method = "GET", body, headers = {}, signal }: RequestOptions = {},
): Promise<T> {
  const isRaw = body instanceof Blob || body instanceof FormData;
  const json = body === undefined ? null : JSON.stringify(body);
  const answer = await fetch(path, {
    method,
    headers:
      isRaw || body === undefined ? headers : { "Content-Type": "application/json", ...headers },
    body: isRaw ? body : json,
    signal: signal ?? null,
  });
  const content = parsed(await answer.text());
  if (!answer.ok) {
    throw new HttpError(answer.status, reasonOf(answer, content));
  }
  return read(content);
}
