import { defineConfig } from "@playwright/test";

// Template-owned. Browser checks (`just browser`) against the built app (`just build` first): section fit at every
// screen size, accessibility (axe), rendered HTML, links and console errors. Uses the system Chrome, as Lighthouse does.
export default defineConfig({
  testDir: "../tests",
  fullyParallel: true,
  // Playwright's default is half the cores; these tests mostly wait on the browser's own processes, so use them all.
  workers: "100%",
  forbidOnly: true,
  reporter: "line",
  outputDir: "../node_modules/.playwright",
  use: { baseURL: "http://127.0.0.1:4398", channel: "chrome" },
  webServer: {
    command: "scripts/preview.sh 4398",
    cwd: "..",
    url: "http://127.0.0.1:4398",
    reuseExistingServer: false,
  },
});
