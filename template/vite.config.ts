import react from "@vitejs/plugin-react";
import { defineConfig } from "vitest/config";

// Page entries: they only mount a page, so coverage leaves them out.
const entries = ["src/main.tsx", "src/ui/gallery/main.tsx", "src/ui/mount.tsx"];

// The Content-Security-Policy `vite preview` sends, so the browser checks and Lighthouse run the app as strictly as
// production should: send the same policy there. Add a source only for a host the app really uses.
const policy = [
  "default-src 'self'",
  "img-src 'self' data:",
  "object-src 'none'",
  "base-uri 'none'",
  "form-action 'self'",
  "frame-ancestors 'none'",
].join("; ");

export default defineConfig({
  plugins: [react()],
  // Each page is its own HTML file (index.html, gallery.html); an unknown path is a 404, so `just browser` finds
  // broken links. An app with a client-side router switches to "spa".
  appType: "mpa",
  preview: { headers: { "Content-Security-Policy": policy } },
  build: { rolldownOptions: { input: ["index.html", "gallery.html"] } },
  test: {
    environment: "jsdom",
    include: ["src/**/*.test.{ts,tsx}"],
    // One process and one jsdom per worker, not one per file. The setup file puts back what each test and file leaves
    // behind, so files stay independent of each other and of their order.
    isolate: false,
    // Vitest leaves one core free by default, which on a two-core CI runner means one worker.
    maxWorkers: "100%",
    setupFiles: [".config/vitest.setup.ts"],
    // A file's first render of a large page takes seconds on a busy machine; the default is 5.
    testTimeout: 20_000,
    // Changed-line coverage (`just coverage-changed`) reads this report.
    coverage: { include: ["src/**"], exclude: entries },
  },
});
