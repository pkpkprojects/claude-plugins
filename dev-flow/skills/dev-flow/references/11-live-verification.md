### Step 5b.5: Live Verification (Conditional)

Live verification proves that the change WORKS. It observes the change's output on a running LOCAL
stack: clicking the UI, calling the API, reading the resulting DB rows. It runs right after the
implementer (and after every fix iteration), before the parallel review round (Step 5c). Tests
and gates still run afterwards (Step 5d). It never replaces them: it is a one-shot proof, while
tests are the regression net.

**Step 5b.5.1: Wanted vs runs (decide BEFORE Step 5.0b creates tasks)**

Compute per phase, mechanically, once the approved plan exists:

```
LIVE_VERIFY_WANTED(phase) =
     LIVE_VERIFY.mode != "never"
 AND ( LIVE_VERIFY.mode == "always"
    OR LIVE_VERIFY_REQUESTED                              # Step 1.2c: the user asked for it
    OR phase.is_bugfix                                    # architect field "Bug fix: Yes"
    OR phase."Live verify" == "Yes"                       # new user-facing flow, new/changed mutating endpoint, cross-module
    OR (count(APPROVED_PLAN phases) >= 2 AND phase is the final phase) )   # big change: verify end to end once

LIVE_VERIFY_RUNS(phase) = LIVE_VERIFY_WANTED(phase) AND LIVE_VERIFY.configured AND LIVE_VERIFY_CONSENT
```

`LIVE_VERIFY.configured` is true when `live_verify.start_command` is set, and either
`live_verify.base_url` is set or `live_verify.driver` is `cli`. Create `VER_N` only for phases
where `LIVE_VERIFY_RUNS` is true.

For every phase where it is WANTED but does not RUN, record `LIVE_STATUS[N] = SKIPPED (<reason:
not configured | consent refused>)`. Never guess URLs or credentials. A SKIPPED or BLOCKED status
on a wanted phase is a needs-human trigger in Step 7.2a and appears in the final report (Step 7.1).
Phases that are not WANTED skip this step silently, by design.

**Step 5b.5.2: Consent (once per session, before Step 5.0b)**

If any phase is WANTED and configured, `live_verify.ask` is `once_per_session` (the default), and
consent was not yet given in this session, ask the user once with `AskUserQuestion`:
"Live verification will start/rebuild the LOCAL stack with `<start_command>` and drive
`<base_url>` with `<driver>`. Allow for this session?" Store `LIVE_VERIFY_CONSENT`. With
`ask: never`, consent is implied by config. Never ask again in the same session.

**Step 5b.5.3: Hard safety rules (copy verbatim into the verifier prompt)**

These rules are enforced by instruction only; the verifier has Bash. The project config must make
them hold technically where possible (read-only DB option, sandbox keys).

```
LOCAL STACK ONLY. Every URL you call (base_url, health_url, API calls, links you follow) must have
host exactly `localhost`, `*.localhost`, an address in 127.0.0.0/8, or `::1`. Parse the host; do
not substring-match. Anything else: do not call it, return BLOCKED. With playwright, block every
non-local request the page makes (analytics, Sentry, Stripe.js, fonts):
`context.route('**/*', r => isLocal(r.request().url()) ? r.continue() : r.abort())`, and list the
blocked hosts in `outputs.md`.
NO REAL OUTBOUND SIDE EFFECTS. Before starting, grep the env files the stack loads (.env, .env.local,
.env.dev, compose env_file entries) for live-mode secrets: `sk_live_`, `rk_live_`, `pk_live_`,
`whsec_` paired with live keys, or production SMTP/SMS/push hosts. If any are found, return BLOCKED
without starting anything. Exercise flows that send mail, SMS, push or payments only when
live_verify.outbound_sinks names a local sink or test mode (e.g. mailpit, stripe test keys);
otherwise mark those criteria BLOCKED.
Never run any command in live_verify.forbidden_commands, nor `docker compose down -v`,
`make compose-down`, or any volume/database drop or reset. Rebuild only with live_verify.start_command.
Direct database access (SQL) is READ ONLY: only SELECT, only through live_verify.db_read_command.
Writes happen only through the app's own flows (clicking, API calls, self_register) or the configured
live_verify.seed_if_missing command.
Use only the dev credentials referenced by live_verify.login ({user_env, password_env} env var
names, or {credentials_doc: <path>}, e.g. a fixtures file holding a seeded LOCAL test account), OR,
with {strategy: self_register}, create your own fresh account through the app's real signup flow
using login.email_pattern. The pattern must start with `livecheck-` and use an `.test` or `.localhost`
domain; refuse any other domain. self_register needs a local mail sink in outbound_sinks; without
one, return BLOCKED.
Seeded account missing? If live_verify.seed_if_missing is set, run its `check` (a SELECT through
db_read_command). Run its `command` ONLY when the check returns zero rows. Never run it when the
account exists, because seed commands may recreate or delete data. The command is subject to
forbidden_commands, the local-only rule and the env-secret check. If it looks destructive beyond the
seeded account, or non-local, return BLOCKED. Zero rows means psql reports `(0 rows)`; anything
else, including an error, is not zero rows.
Reading an outbound sink (e.g. Mailpit) through `docker compose exec` is allowed: the URL then
resolves inside the stack (`localhost` in the container or the compose service name). Never call a
non-local host from the host side.
Follow live_verify.notes for login quirks such as 2FA codes.
Never use real customer or production credentials. Never paste credential values into reports.
Driver: playwright (headless), ios-simulator (via the ios-simulator-driver skill), http, or cli.
```

**Step 5b.5.4: Dispatch the live verifier**

`VER_N` is created in Step 5.0b (blocked by `IMPL_N`) for running phases only. Dispatch a fresh
acceptance-reviewer instance in Live Verification mode:

```
Tool: Agent
subagent_type: dev-flow:acceptance-reviewer
name: "live-verifier-{slot}"
```

There is one local stack, running one working tree, so live verification is SERIALIZED: never run
two verifiers at once. When two implementer slots are active, queue the second `VER_N` until the first
reports. The stack must be rebuilt from the phase's own HEAD before each run.

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).
1. Role and task: "You are the live-verifier. Your assigned task ID is {VER_N}. Follow the Step 5.0c
   task lifecycle contract. Use Live Verification mode: read
   `agent-references/acceptance-reviewer/live-verification.md` first."
2. The phase acceptance criteria VERBATIM, `DIFF_RANGE` (to know which screens/endpoints changed),
   `is_bugfix` and, for bug fixes, `BUG_REPORT` verbatim (the reproduction steps).
3. The `live_verify` config block serialized as YAML, and the safety rules from Step 5b.5.3 verbatim.
4. `ui_touched`: true when `git diff --name-only DIFF_RANGE` matches `live_verify.ui_globs` (for the final
   phase of a multi-phase plan, use `{start_commit}..HEAD` so earlier phases' screens are covered) (or the
   phase has `UI work required: Yes`). When true, the verifier also captures the design-system
   evidence pack for the UX visual review.
5. Output: `{SESSION_DIR}/reviews/phase-N-live.md` (the verdict) and the raw evidence under
   `{SESSION_DIR}/reviews/phase-N-live/` (screenshots, `outputs.md`, `db-deltas.md`,
   `computed-styles.json`). The raw evidence contains observations only, no verdict.

Do NOT include the implementer's report or claims.

**Step 5b.5.5: Evaluate**

- `PASS`: `VER_N` is completed by the verifier. Set `LIVE_STATUS[N] = PASS`, then dispatch the
  parallel review round (Step 5c.0).
- `FAIL`: the change does not work. Do NOT start reviewers. Go to Step 5e with the live findings
  only, which is cheaper than reviewing broken code. Step 5e counts this as an iteration.
- `BLOCKED` (the stack does not start, credentials are missing, a non-local URL, live keys):
  fix the prerequisite and resume the same task. If it cannot be resolved, the orchestrator
  retires `VER_N` or `RE_VER_N` per Step 5.0b "Orchestrator retirements" and sets
  `LIVE_VERIFY_RUNS(N) = false`. The task is marked completed with the note "retired: BLOCKED, not PASS", so
  the reviewers blocked by it are released. Set `LIVE_STATUS[N] = BLOCKED (<reason>)` and
  continue to Step 5c.0. Step 7.2a then requires a human.
