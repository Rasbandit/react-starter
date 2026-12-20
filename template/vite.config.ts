import react from "@vitejs/plugin-react";
import { defineConfig } from "vitest/config";

// Page entries: they only mount a page, so coverage leaves them out.
const entries = ["src/main.tsx", "src/ui/gallery/main.tsx", "src/ui/mount.tsx"];

export default defineConfig({
  plugins: [react()],
  // Each page is its own HTML file (index.html, gallery.html); an unknown path is a 404, so `just browser` finds
  // broken links. An app with a client-side router switches to "spa".
  appType: "mpa",
  build: { rolldownOptions: { input: ["index.html", "gallery.html"] } },
  test: {
    environment: "jsdom",
    include: ["src/**/*.test.{ts,tsx}"],
    // Changed-line coverage (`just coverage-changed`) reads this report.
    coverage: { include: ["src/**"], exclude: entries },
  },
});
