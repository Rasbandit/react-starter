import type { KnipConfig } from "knip";
import base from "./.config/knip.base.json" with { type: "json" };

// Project-owned: add project settings here. The template's live in .config/knip.base.json.
export default { ...base } satisfies KnipConfig;
