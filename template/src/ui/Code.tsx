import "./type.css";

interface CodeProps {
  /** Text a reader copies or types as is: an address, a command, a file name. */
  readonly children: string;
}

/** Inline monospace text inside a line. */
export function Code({ children }: CodeProps) {
  return <code data-ui="code">{children}</code>;
}
