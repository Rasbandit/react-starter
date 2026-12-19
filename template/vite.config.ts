import react from "@vitejs/plugin-react";
import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [react()],
  test: {
    environment: "jsdom",
    // Changed-line coverage (`just coverage-changed`) reads this report. main.tsx only mounts the app.
    coverage: { include: ["src/**"], exclude: ["src/main.tsx"] },
  },
});
