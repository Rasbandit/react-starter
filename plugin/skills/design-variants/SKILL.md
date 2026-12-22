---
name: design-variants
description: Show 3 design options side by side in the gallery so the owner can choose. Use for any look or layout decision.
---

1. Create `src/ui/gallery/Variants.tsx` with options A, B and C built from `src/ui` components. A look the components cannot make yet is a temporary variant in the component (and its CSS), not a one-off.
2. Render `<Variants />` at the top of `src/ui/gallery/Gallery.tsx`.
3. Options must differ in a way the owner can name (hierarchy, density, emphasis), not by small tweaks.
4. `just build && vite preview`, screenshot `/gallery.html` at 390 and 1280 px wide, in the light and the dark theme (skill: `visual-check`), and ask the owner to pick, describing each in plain words.
5. Keep the winner as the default, delete the losing variants, `Variants.tsx` and its use. Record the choice and why in `docs/taste.md`. Run `just check`.

Changes to `src/ui/` are template-owned: once chosen, move a lasting variant into the starter (skill: `promote-pattern`).
