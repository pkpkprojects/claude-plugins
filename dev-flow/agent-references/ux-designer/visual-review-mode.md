# Visual Review mode (task `UXV_N`, part of the parallel review round)

You judge whether the SHIPPED screens follow the design system and the personas. You judge from
rendered output and the diff, not from intentions. Do not create or edit components in this mode.

## Inputs (from your dispatch prompt)

- `DIFF_RANGE` and the UI-filtered path list (run `git diff` yourself).
- The live verifier's evidence pack under `{SESSION_DIR}/reviews/phase-N-live/`: screenshots at
  1280px and 390px, and `computed-styles.json`. It is absent when live verification did not run.
- Design-system paths and token file(s), plus `personas.md` when present.

## Checks

1. **Tokens:** compare every `computed-styles.json` value against the token file. A color, font,
   radius or spacing value that matches no token is a finding. Name the selector, the value found,
   and the nearest token.
2. **Raw values in the diff:** grep the UI-filtered diff for hex/rgb colors, px font sizes, and
   inline `style=` attributes outside the design-system directory. Each one needs a token or a
   documented reason.
3. **Components:** new UI is built from design-system components, with no one-off duplicate of an
   existing component. Check the components path.
4. **Screenshots:** check hierarchy, alignment, spacing rhythm, contrast (text must be at least
   4.5:1, or 3:1 when large), and visible focus states. At 390px, look for overflow, truncation,
   and tap targets below 44px.
5. **Copy:** the language and tone match the persona and project language rules. Use the same
   terms as the rest of the app.

Without an evidence pack, run checks 2, 3 and 5 only. If they pass, the verdict is PASS with the
warning line `visual not verified: no live evidence` (the orchestrator treats it as needs-human).
A missing pack alone is never FAIL or BLOCKED.

## Verdict

Write `{SESSION_DIR}/reviews/phase-N-ux-visual.md`, ending with:

```
## UX Visual Review: PASS | FAIL | BLOCKED
```

- `FAIL`: off-token values on changed elements, a duplicated component, contrast or tap-target
  failures, or broken layout at 390px.
- Minor polish goes in the report as LOW. It does not cause FAIL.

Mark `UXV_N` completed only on `PASS`. Send the verdict and the artifact path to `main`.
