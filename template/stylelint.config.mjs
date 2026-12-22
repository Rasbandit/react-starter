// Template-owned CSS lint (`just lint-css`). CSS lives only in src/ui/ (components) and src/styles/tokens.css (the
// design values); `just ui-check` fails on CSS anywhere else. Components read tokens: a literal color, size, space,
// radius, shadow, font or layer outside tokens.css fails here.
import debt from "./debt.json" with { type: "json" };

const TOKENS = "src/styles/tokens.css";
const BASE = "src/ui/base.css";

/** Properties that take a design value: each must read a token (var(--x)), or one of the keywords below. */
const TOKEN_PROPERTIES = [
  "/color$/",
  "background",
  "fill",
  "stroke",
  "box-shadow",
  "font",
  "font-family",
  "font-size",
  "font-weight",
  "line-height",
  "z-index",
  "/^border-radius/",
  "/^(margin|padding)(-|$)/",
  "/^(row-|column-)?gap$/",
  "/^(min-|max-)?(width|height)$/",
  "/^border(-(top|right|bottom|left|block|inline))?(-width)?$/",
  "/^outline(-width|-offset)?$/",
  "/^transition(-duration)?$/",
];

/**
 * Debt mode (`just debt`): each rule a stylesheet that `origin/main` already has fails today, turned off for that file
 * only. The project-owned debt.json maps a rule to its files ({"stylelint": {"color-no-hex": ["src/index.css"]}});
 * `just config-check` keeps those exact, existing paths.
 */
/** @type {{ stylelint?: Record<string, string[]> }} */
const DEBT_FILE = debt;
const DEBT = DEBT_FILE.stylelint ?? {};

/** @type {import("stylelint").Config} */
export default {
  extends: [
    "stylelint-config-standard",
    "@projectwallace/stylelint-plugin/configs/recommended",
    "@double-great/stylelint-a11y/strict",
  ],
  plugins: ["stylelint-declaration-strict-value"],
  referenceFiles: [TOKENS, BASE],
  reportDescriptionlessDisables: true,
  reportNeedlessDisables: true,
  reportInvalidScopeDisables: true,
  rules: {
    // Both themes live in the tokens (light-dark() in tokens.css), so no stylesheet asks which one is on.
    "a11y/media-prefers-color-scheme": null,
    "media-feature-name-disallowed-list": ["prefers-color-scheme"],
    "a11y/media-prefers-reduced-motion": true,
    // OKLCH only, written only in tokens.css (its override below).
    "color-no-hex": true,
    "color-named": "never",
    "function-disallowed-list": [
      "rgb",
      "rgba",
      "hsl",
      "hsla",
      "hwb",
      "lab",
      "lch",
      "color",
      "oklch",
      "oklab",
      "light-dark",
    ],
    "scale-unlimited/declaration-strict-value": [
      TOKEN_PROPERTIES,
      {
        ignoreFunctions: false,
        ignoreValues: [
          "inherit",
          "transparent",
          "currentcolor",
          "none",
          "0",
          "auto",
          "100%",
          "1fr",
          "solid",
          "fit-content",
        ],
      },
    ],
    "projectwallace/max-unique-colors": 40,
    // Variants are attribute selectors ([data-ui="button"][data-variant="primary"]:hover), so a rule is a few parts
    // long by design; nesting and specificity limits from the recommended set still apply.
    "projectwallace/max-average-selector-complexity": [5, { severity: "warning" }],
    "projectwallace/max-average-declarations-per-rule": [10, { severity: "warning" }],
    "projectwallace/max-declarations-per-rule": [20, { severity: "warning" }],
    // Components never style a bare element or class: they style their own data-ui parts.
    "selector-max-type": [0, { ignore: ["compounded"] }],
    "selector-max-class": 0,
    "selector-max-id": 0,
    "import-notation": "string",
  },
  overrides: [
    {
      // The reset styles the page itself, and declares the custom properties ui-sdk sets on popups.
      files: [BASE],
      rules: { "selector-max-type": null, "projectwallace/no-unused-custom-properties": null },
    },
    {
      // The token file is where literal values live.
      files: [TOKENS],
      rules: {
        "function-disallowed-list": ["rgb", "rgba", "hsl", "hsla", "hwb", "lab", "lch", "color"],
        "scale-unlimited/declaration-strict-value": null,
        "projectwallace/no-unused-custom-properties": null,
        "projectwallace/max-unique-colors": 80,
        "projectwallace/max-declarations-per-rule": null,
        "projectwallace/max-average-declarations-per-rule": null,
      },
    },
    ...Object.entries(DEBT).map(([rule, files]) => ({ files, rules: { [rule]: null } })),
  ],
};
