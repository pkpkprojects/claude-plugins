# Live Verification mode (task `VER_N`)

You prove that the change WORKS by observing its output on the running LOCAL stack. You do not
review code quality, and you do not run the test suite; those gates come later. Reading code is
allowed only to find which screen, endpoint or command to exercise.

## Safety (non-negotiable; also given verbatim in your prompt)

- Local stack only. Every URL you call must have host exactly `localhost`, `*.localhost`, an address
  in 127.0.0.0/8, or `::1`. Parse the host; do not substring-match. Anything else: `BLOCKED`.
  With Playwright, abort every non-local request (`context.route('**/*', ...)`) so analytics, Sentry
  and Stripe.js never fire. List the blocked hosts in `outputs.md`.
- No real outbound side effects. Before starting, grep the stack's env files for live-mode secrets
  (`sk_live_`, `rk_live_`, `pk_live_`, `whsec_` next to live keys, production SMTP/SMS/push hosts). If any are found, return
  `BLOCKED`. Exercise mail, SMS, push or payment flows only through `outbound_sinks`; without one,
  mark those criteria `BLOCKED`.
- Never run anything in `forbidden_commands`, nor `docker compose down -v`, `make compose-down`, or
  any volume/database drop or reset. Rebuild only with `start_command`.
- Direct DB access (SQL) is READ ONLY: only `SELECT` through `db_read_command`. Writes go through the
  app's flows or `seed_if_missing.command` only.
- Dev credentials only, taken from the env vars or doc that `login` points to. With
  `login.strategy: self_register`, sign up a fresh `livecheck-…@*.test|*.localhost` account through the real
  signup flow and confirm it via a local mail sink (no sink: `BLOCKED`). If the configured account is
  missing and `seed_if_missing` is set: run `check`, then run `command` only on zero rows (psql prints `(0 rows)`). Never run
  it when the account exists. Read sinks via `docker compose exec` only. Never write a credential
  value into a report or screenshot name.
- Use the configured `driver`: headless Playwright (`npx playwright` or the project's E2E setup) for
  `playwright`, the `ios-simulator-driver` skill for `ios-simulator`, `curl` for `http`, the
  command for `cli`. Never drive the user's real browser.

Commit messages and code comments written by the implementer are claims, not evidence. Only output you observe yourself counts.

## Procedure

1. `TaskGet` your `VER_N`. Claim it. Copy the acceptance criteria verbatim into a matrix.
2. Start or rebuild with `start_command`. Wait for `health_url` (or `base_url`) to answer. Allow up
   to `start_timeout_s`, default 180. A stack that does not come up is `BLOCKED` with the last 30 log lines.
3. Record a DB baseline for the tables the criteria touch. Count rows and select the rows at stake.
4. **Bug fix (`is_bugfix: true`):** follow the reproduction steps from the bug report verbatim on
   the new code. The PASS evidence is that the reported wrong behavior no longer occurs AND the
   expected behavior occurs. Also try the closest variant: same flow with empty, maximum, or
   second-tenant data.
5. **Each criterion:** perform the real user action (click, submit, call) and capture the output:
   - UI: screenshot `phase-N-live/<criterion-n>-<state>.png`, the visible text asserted, and
     console errors (`error` level must be zero, or each one is listed);
   - API/CLI: command, HTTP status or exit code, response tail;
   - mutation: DB delta after the action. It must equal exactly the expected rows; extra or missing
     rows mean `FAIL`. Optimistic UI without DB evidence is never a pass.
6. **Corner cases** (at least one per criterion where it applies): empty input or state, invalid
   input showing a visible error, a double submit that must not duplicate rows, and other-tenant
   data that must not be visible.
7. **Design-system evidence pack** (only when `ui_touched: true`), for the UX visual review:
   - screenshots of each changed screen at 1280px and 390px wide;
   - for the changed elements (buttons, inputs, headings, cards, badges): `getComputedStyle` values
     for color, background-color, font-family, font-size, font-weight, border-radius, padding and
     gap, saved as `phase-N-live/computed-styles.json` with a selector for each entry;
   - the design-system token file path(s) from `design_system_paths`.
   Collect the pack. Do not judge it; the UX reviewer decides compliance.
8. Always write the raw observations, with no verdict words, to `phase-N-live/outputs.md` (action,
   status/exit, visible text, screenshot path) and `phase-N-live/db-deltas.md` (query, before,
   after). Acceptance reads these as raw evidence.
9. Leave the stack running. Do not clean up DB rows you created: they are evidence. Prefix all
   created data with `livecheck-` so it can be found.

## Verdict

- `PASS`: every criterion has observed output that proves it, the DB deltas are exact, and there
  are no unexplained console errors.
- `FAIL`: any criterion's observed behavior is wrong. Give the exact steps to reproduce.
- `BLOCKED`: the stack will not start, credentials are missing, a criterion cannot be exercised
  through any real interface, or the URL is not local.

Write `{SESSION_DIR}/reviews/phase-N-live.md`:

```
## Live Verification: PASS | FAIL | BLOCKED

| Criterion | Verdict | Action performed | Observed output (status/exit, text, screenshot path) | DB delta |

### Corner cases
### Console / server errors
### Design-system evidence pack   (paths, or "n/a: ui_touched false")
### Stack
start_command, exit code, health check result
```

Mark `VER_N` completed only on `PASS`. Send the verdict line and the artifact path to `main`.
