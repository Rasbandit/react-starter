// Template-owned. Shows `fallback` in place of children that throw while rendering. React needs a class for this; the
// error itself goes to the root's onCaughtError (mount.tsx).
import { Component, type ReactNode } from "react";

interface ErrorBoundaryProps {
  readonly children: ReactNode;
  readonly fallback: ReactNode;
}

interface ErrorBoundaryState {
  readonly status: "working" | "failed";
}

export class ErrorBoundary extends Component<ErrorBoundaryProps, ErrorBoundaryState> {
  override state: ErrorBoundaryState = { status: "working" };

  static getDerivedStateFromError(): ErrorBoundaryState {
    return { status: "failed" };
  }

  override render(): ReactNode {
    return this.state.status === "failed" ? this.props.fallback : this.props.children;
  }
}
