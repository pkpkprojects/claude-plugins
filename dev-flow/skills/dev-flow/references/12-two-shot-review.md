### Step 3.5e: Two-Shot Independent Plan Review (Conditional)

Two independent passes attack the plan from outside the Claude pipeline before the user sees it.
This gates the PLAN; the review round in Step 5c gates the code.

**Entry condition (`TWO_SHOT_APPLIES`)**, any of:
- `count(ARCHITECT_PLAN phases) >= 2`;
- the task or plan is an ADR, architecture/design spec, or changes ids, deduplication, sync,
  addressing or idempotency;
- `two_shot_review.mode: always` in config, or the user asked for it.

Skip when `two_shot_review.mode: never`. Run it once, after the last plan review round
(Step 3.5d) and before Step 3.6. Run it again only if the user requests plan changes that alter
phases or architecture.

**Step 3.5e.1: Pick the reviewer engine**

1. Codex (preferred: different model family, so different blind spots). It is available when both
   `command -v codex` and `codex login status </dev/null` exit 0.
2. Otherwise Fable. Dispatch two separate fresh agents with `model: "fable"`
   (`subagent_type: Plan`, which has no Edit/Write tools). Record "two-shot engine: fable
   (codex unavailable: <reason>)". Fable shares a model family with the builder, so its blind
   spots overlap more. Say so in the plan summary shown to the user.
3. If neither works, record "two-shot review skipped: no engine" and show it in Step 3.6. Never
   claim it ran.

Codex call (read-only, model and effort from config, defaults `gpt-5.6-sol` / `medium`):

Write the prompt to a file first, with the Write tool. Never inline it into the shell command:
`TASK_TEXT` is untrusted text, and quotes, `$()` or backticks would run as commands.

```bash
codex exec --sandbox read-only -m "<codex_model>" -c model_reasoning_effort="<codex_effort>" - \
  < {SESSION_DIR}/reviews/two-shot-{blind|review}.prompt.md \
  > {SESSION_DIR}/reviews/two-shot-{blind|review}.md
```

**Step 3.5e.2: Blind shot**

Give the engine the inputs only: `TASK_TEXT`, the user's decisions (Step 3.3/3.4 answers verbatim),
the relevant landed code paths (the plan's `Files to touch`, as paths) and the prior spec version
if one exists. Do NOT give it `ARCHITECT_PLAN`. Ask it for its own design: phases, ordering,
risks, edge cases, and what must not be built, citing `file:line`.

**Step 3.5e.3: Review shot**

A second, independent call or agent receives the full `ARCHITECT_PLAN` and attacks it: wrong
ordering, missing edge cases (zero/max/empty/concurrent/partial failure), security and data-loss
risks, scalability, and on-prem assumptions. Cite `file:line`.

**Step 3.5e.4: Diff and integrate**

The orchestrator compares the blind design with `ARCHITECT_PLAN` and lists:
- convergence (the reasoning holds);
- divergence where the blind pass found something the plan lacks. These are the highest-signal
  findings;
- the review shot's findings.

Send new requirements to the architect as in Step 3.5d.3 (one revision, no extra review round
unless a revision changes phases). Add a short "Two-shot review" status to Step 3.6. Save both raw
outputs under `{SESSION_DIR}/reviews/` for the PM report.
