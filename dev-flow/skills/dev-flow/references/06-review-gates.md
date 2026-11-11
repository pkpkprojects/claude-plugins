### Step 5c.0: Parallel Review Round

All reviewers of a phase run AT THE SAME TIME, after the change is proven to work (Step 5b.5 PASS,
or right after the implementer when `VER_N` does not exist). In ONE message, dispatch every review
of the round whose task exists: security (Step 5c.2), each applying domain (Step 5c.4), legal
(Step 5c.5) and UX visual (Step 5c.7). Each reviewer gets its own context per the Context Contract;
none sees another's report.

**Wait for EVERY reviewer of the round** before evaluating. Never enter Step 5e while a sibling is
still running: one fix iteration gets all findings at once. Then run Step 5c.6 when domain handoffs
exist and legal applies, and finally Step 5c.8 (Round Exit).
Steps 5c.3, 5c.4.3 and 5c.5.2 only parse and store each verdict; they do not route.

### Step 5c: Security Review

As part of the parallel review round (Step 5c.0), dispatch a **security-reviewer agent** as a team member:

**Step 5c.1: Resolve the diff range (do NOT paste the diff)**

Per the Context Contract (`references/10-agent-dispatch-and-flow.md`), reviewers receive a reference,
not code. Set `PHASE_HEAD` with `git rev-parse HEAD` (or the slot's last commit when slots run in parallel) and
use the `PHASE_BASE` recorded before the implementer was dispatched (Step 5b), so
`DIFF_RANGE = PHASE_BASE..PHASE_HEAD -- <files_to_touch of this phase>` (plus `-- <sub-project path>`
in a monorepo). Read both SHAs from the header of `phase-N-implementation.md`. If they are absent
(resumed session), ASK THE USER for them; never guess from `git log`. For parallel slots, dispatch
reviewers per slot, or once on the union of the scoped paths.
Verify with `git diff --stat DIFF_RANGE`. Never summarize or paraphrase the diff.

**Step 5c.2: Dispatch security-reviewer**

```
Tool: Agent
subagent_type: dev-flow:security-reviewer
name: "security-reviewer"
```

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).

1. **Role and task assignment**: "You are the security-reviewer agent. Your assigned task ID is
   {SEC_N}. Follow the Step 5.0c task lifecycle contract. Review the following code changes for
   security vulnerabilities."

2. **Diff scope**: `DIFF_RANGE: <base_sha>..<head_sha>` and the instruction "run `git diff` / `git show`
   for this range yourself and Read any repo file you need". Do NOT include the implementer's report,
   summary or claims.

3. **Security profile**:
   - `project.type`
   - `project.stack`
   - Trust boundaries and auth model, copied verbatim from config/plan (state "not documented" if absent)
   - The phase title (verbatim from the plan); no implementer narrative

4. **Security checks from RESOLVED_CHECKS**: Include the full `security` section from checks.yaml, but only checks where `run: true`. Format each check with its id, name, scope, and rules.

5. **Extra instructions**: The value of `agents.security-reviewer.extra_instructions` from config.

6. **Output format instruction**:
   ```
   Produce your review in this exact format:

   ## Security Review Result

   **Verdict: PASS | FAIL**

   ### Findings

   For each finding:
   - **Severity**: CRITICAL / HIGH / MEDIUM / LOW / INFO
   - **Check ID**: [which check from checks.yaml this relates to]
   - **File**: [file path]
   - **Line(s)**: [line numbers]
   - **Description**: [what the issue is]
   - **Recommendation**: [how to fix it]

   ### Summary
   [Brief summary of security posture]

   A verdict of FAIL requires at least one CRITICAL or HIGH finding.
   MEDIUM findings result in PASS with warnings.
   LOW and INFO are informational only.
   ```

**Step 5c.3: Evaluate security review result**

Parse the security reviewer's output:
- Extract `Verdict` (PASS or FAIL)
- Extract all findings with their severities
- If `PASS`: complete `SEC_N` and record the verdict for Step 5c.8.
- If `FAIL`: leave `SEC_N` in progress and record the findings for Step 5c.8 (it routes to Step 5e).

### Step 5c.4: Domain Reviews (Conditional)

**Entry condition:** `domain_applies(domain, phase)` is true for at least one
domain in `DOMAIN_REVIEWS`.

1. Recompute `domain_applies` now that the actual diff exists. If a domain applies but has no
   task in the current chain, create it now before dispatching anything: blocked by the current
   `REVIEW_BASE_N` (`VER_N`/`RE_VER_N`, else `IMPL_N`/the fix task), and added to the `blockedBy` of
   the current acceptance task (`ACC_N`/`RE_ACC_N`).
2. Dispatch one reviewer per applicable domain, in parallel:

   ```
   Tool: Agent
   subagent_type: {DOMAIN_REVIEWS[domain].agent}
   name: "{domain}-reviewer"
   ```

   **Prompt must include ALL of the following inline:**

   - **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).
   - Role and task assignment: "You are the {domain}-reviewer agent. Your assigned task ID is
     {DOM_N_domain}. Follow the Step 5.0c task lifecycle contract. Use Mode 2: Code Review."
   - `DIFF_RANGE` plus the domain-filtered path list (`git diff --name-only DIFF_RANGE` matched against
     the domain's `triggers`); the reviewer runs `git diff DIFF_RANGE -- <those paths>` itself. Also the
     names-only list `git diff --name-only DIFF_RANGE` (paths, not content) so it can Read what it
     needs or return `BLOCKED` for cross-domain changes. Plus the
     relevant plan section (the phase's `#### Phase N:` block, verbatim). No other diff, no implementer report.
   - The domain config serialized as YAML (including `overrides`)
   - The domain's checklists in full (for billing: plus the shared legal subscription checklists)
   - `project.type`, `project.stack`, `project.name`
   - `agents.{agent-name}.extra_instructions`
   - Output format: the agent's own report format ending with `## {Domain} Review: PASS | FAIL`

3. **Wait for every domain review of the phase** before evaluating; never enter Step 5e while a
   sibling review is still running. Then, per report: extract the verdict and findings, save it to
   `{SESSION_DIR}/reviews/phase-N-{domain}.md`, and keep it for the PM report.
   - `PASS`: complete that `DOM_N_{domain}`; record for Step 5c.8.
   - `FAIL`: leave that `DOM_N_{domain}` in progress; record its findings for Step 5c.8.
4. Collect every "Handoff to legal-reviewer" line. Legal ran in parallel, so these go to the legal
   reviewer through Step 5c.6. `BILLING_REVIEWED` was fixed before dispatch as
   `domain_applies(billing, phase)`. When `LEGAL_REVIEW_APPLIES` is false,
   handoff lines are reported to the user in Step 7.1 as open legal questions; they are never
   dropped silently.

### Step 5c.5: Legal Compliance Review (Conditional)

**Entry condition:** `LEGAL_REVIEW_APPLIES` is true.

**Step 5c.5.1: Dispatch legal-reviewer**

Create a team member for legal review:

```
Tool: Agent
subagent_type: dev-flow:legal-reviewer
name: "legal-reviewer"
```

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).

1. **Role and task assignment**: "You are the legal-reviewer agent. Your assigned task ID is {LEG_N}.
   Follow the Step 5.0c task lifecycle contract. Review the following code changes for legal
   compliance. Use Mode 2: Code/Feature Review."

2. **Legal fact base (mechanical, no full diff)**: the plan's phase block (verbatim); `DIFF_RANGE`;
   the data-model/schema change paths (`git diff --name-only DIFF_RANGE` matched against
   migration/schema/entity globs from config, else the plan's data-model section); the dependency
   changes (`git diff DIFF_RANGE -- <manifest and lockfile paths>`: SDKs, analytics); the user groups
   (e.g. minors) and the data-collection points listed in the plan/config, copied verbatim. The
   reviewer may Read any repo path it names. For the FINAL phase (and any phase whose paths match the
   legal globs) also pass the mechanical cumulative pass `git diff {start_commit}..HEAD -- <legal globs>`
   (default globs: consent, cookie, privacy, i18n/copy, retention, analytics, age/dob paths;
   override with `legal.final_pass_globs`). If these facts are insufficient it must return `BLOCKED`
   listing the missing facts (then add them and resume the same task). Do NOT paste the UI/logic diff
   or include the implementer's report.

3. **Phase description**: The phase title and description, verbatim from the plan.

4. **Legal configuration**: Full `LEGAL_CONFIG` serialized as YAML.

5. **Matching checklists**: Full content of all `LEGAL_CHECKLISTS`.

6. **Project configuration**: `project.type`, `project.stack`, `project.name`.

7. **Extra instructions**: The value of `agents.legal-reviewer.extra_instructions` from config.

7a. **Domain handoffs**: `BILLING_REVIEWED = true|false` for this phase (computed before dispatch as
   `domain_applies(billing, phase)`). Domain handoff lines do not exist yet at dispatch. They arrive
   later through Step 5c.6, or, in a fix iteration, in the re-review prompt. When false, the legal reviewer also reports the
   `owner: billing` checks of shared checklists; pass it `domain_reviews.billing.overrides` and
   `domain_reviews.billing.enforce_policies` for those checks.

8. **Output format instruction**:
   ```
   Produce your review in this exact format:

   ## Legal Compliance Review: [PASS/FAIL]

   ### Project Context
   - **Jurisdictions:** [list]
   - **Sectors:** [list]

   ### Findings

   | ID | Area | Status | Severity | Confidence |
   |----|------|--------|----------|------------|
   | GDPR-01 | ... | NON-COMPLIANT | CRITICAL | 95% |

   For each NON-COMPLIANT or NEEDS REVIEW finding:
   - **ID**: [check ID or CUSTOM-N]
   - **Area**: [legal area]
   - **Status**: COMPLIANT / NON-COMPLIANT / NEEDS REVIEW
   - **Severity**: CRITICAL / HIGH / MEDIUM / LOW / INFO
   - **Confidence**: [percentage]
   - **File**: [file path]
   - **Description**: [what the issue is]
   - **Remediation**: [how to fix it]

   ### Acknowledged Decisions
   [List overrides that were applied, with their reasons]

   ### Summary
   - Compliant: [N]
   - Non-Compliant: [N]
   - Needs Review: [N]
   - Acknowledged: [N]
   - **Verdict: PASS** (no CRITICAL findings) / **FAIL** (has CRITICAL findings)

   ### Recommendations
   [Prioritized list]
   ```

**Step 5c.5.2: Evaluate legal review result**

Parse the legal reviewer's output:
- Extract `Verdict` (PASS or FAIL)
- Extract all findings
- Store full report text as `LEGAL_REVIEW_REPORT` for PM and orchestrator to save
- If `PASS`: complete `LEG_N`; record for Step 5c.8.
- If `FAIL` (CRITICAL findings): leave `LEG_N` in progress; record its findings for Step 5c.8.

### Step 5c.6: Legal Handoff Follow-up (Conditional)

**Entry condition:** `LEGAL_REVIEW_APPLIES` is true and the round produced at least one domain
"Handoff to legal-reviewer" line.

If any reviewer of the round FAILED, do not create a handoff task. Carry the handoff lines verbatim
into the next iteration's legal re-review prompt (`RE_LEG_N`) instead. Otherwise create
`LEG_HANDOFF_N` (`RE_LEG_HANDOFF_N` in a re-review round) with NO `blockedBy` (every domain has
already reported), add it to the `blockedBy` of the current acceptance task, and resume the SAME
legal reviewer (its context is preserved):
`SendMessage(to="legal-reviewer", message="Task {LEG_HANDOFF_N}. Domain handoffs: <lines verbatim>.
Re-assess only these. Reply with ## Legal Compliance Review: PASS | FAIL")`. Evaluate it like
Step 5c.5.2. Its verdict joins the round result.

### Step 5c.7: UX Visual Review (Conditional)

**Entry condition:** `UXV_N` exists (Step 5.0b).

```
Tool: Agent
subagent_type: dev-flow:ux-designer
name: "ux-visual-reviewer"
```

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).
1. Role and task: "You are the ux-visual-reviewer. Your assigned task ID is {UXV_N}. Follow the
   Step 5.0c task lifecycle contract. Use Visual Review mode (Mode 2 step 5)."
2. `DIFF_RANGE` and the UI-filtered path list (`git diff --name-only DIFF_RANGE` matched against
   `live_verify.ui_globs`, else the phase's UI files). No implementer report.
3. The live evidence pack path `{SESSION_DIR}/reviews/phase-N-live/` (raw observations, no verdict)
   when `LIVE_STATUS[N] = PASS`; otherwise the line "no live evidence".
4. `project.design_system_path`, `live_verify.design_system_paths` (token files),
   `project.components_path`, and the `personas.md` path if present.
5. Output: `{SESSION_DIR}/reviews/phase-N-ux-visual.md` ending with `## UX Visual Review: PASS | FAIL | BLOCKED`.

On `PASS`, complete `UXV_N`. On `FAIL`/`BLOCKED`, leave it in progress. Record the verdict for Step 5c.8.

### Step 5c.8: Round Exit

After every reviewer of the round (and `LEG_HANDOFF_N`, if created) has reported:
- **All PASS:** proceed to Step 5d (tests and gates).
- **Any FAIL:** proceed to Step 5e with the merged findings of EVERY failed reviewer, in one
  feedback document.
- **Any BLOCKED** (and no FAIL): supply the missing prerequisite and resume that reviewer with the
  same task ID. If the prerequisite cannot be resolved, escalate to the user. Do not start Step 5d
  while a review is BLOCKED.

### Step 5d: Acceptance Review

After every task of the parallel review round passes (Step 5c.8), dispatch an **acceptance-reviewer agent**
as a team member. It runs the tests and gates LAST, targeted tests first:

**Step 5d.1: Resolve the diff range**

Same as Step 5c.1 -- `DIFF_RANGE` for this phase (including fix commits). Never paste the diff.

**Step 5d.2: Dispatch acceptance-reviewer**

```
Tool: Agent
subagent_type: dev-flow:acceptance-reviewer
name: "acceptance-reviewer"
```

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).

1. **Role and task assignment**: "You are the acceptance-reviewer agent. Your assigned task ID is
   {ACC_N}. Follow the Step 5.0c task lifecycle contract. Verify that the implementation meets all
   acceptance criteria and quality standards."

2. **Diff scope**: `DIFF_RANGE: <base_sha>..<head_sha>`; the reviewer runs `git diff` for it itself.
   Do NOT include the implementer's report, reasoning, self-claims or test results, the architect's
   rationale, the full plan, or other gates' verdicts: verification must be independent.

3. **Phase acceptance criteria**: The exact acceptance criteria stored in the assigned acceptance
   task, copied verbatim from the approved plan. Instruct the reviewer to map every criterion to
   independently obtained evidence. Missing, ambiguous, or unverifiable criteria mean `BLOCKED`.

4. **Full RESOLVED_CHECKS**: All checks from checks.yaml (standard + security + optional where `run: true`), fully resolved with inheritance. Include check ids, names, commands, and rules.

5. **How to run checks**: the test and lint commands (and build command when configured) from
   `RESOLVED_CHECKS`/config, plus `project.type` and `project.stack`.

5b. **Live evidence**: the directory `{SESSION_DIR}/reviews/phase-N-live/` when `LIVE_STATUS[N] = PASS`.
   It holds raw observations only (screenshots, `outputs.md`, `db-deltas.md`), not the verdict file;
   otherwise omit.

6. **Extra instructions**: The value of `agents.acceptance-reviewer.extra_instructions` from config.

7. **Execution flags**:
   - `is_final_phase`: Run `speed:fast` checks for every phase. Run `speed:slow` checks (for example E2E or Behat) only for the final phase.
   - `is_bugfix`: Verify the separate RED and GREEN commits using the acceptance-reviewer's Bug Fix Proof procedure.

8. **Output format instruction**:
   ```
   Produce your review in this exact format:

   ## Acceptance Review Result

   **Verdict: PASS | FAIL | BLOCKED**

   ### Acceptance Criteria
   MANDATORY evidence matrix, one row per criterion from the plan (row = **[Criterion text]**: PASS | FAIL | BLOCKED, with evidence):
   | Criterion | Verdict (PASS/FAIL/BLOCKED) | Command | Exit code | Output (last ~10 lines) | file:line |

   ### Check Results
   For each active check:
   - **[check_id]** ([check_name]): PASS | FAIL | SKIP
     - Command, exit code, output tail (last ~10 lines) for every tests/lint/build run
     - [Details or findings]

   ### Code Quality Notes
   - [Any observations about code quality, patterns, naming, etc.]

   ### Summary
   [Brief overall assessment]

   A verdict of FAIL requires at least one unmet acceptance criterion
   or a failing mandatory check (standard checks with run: true).
   PASS requires every acceptance criterion and every applicable mandatory check to pass.
   BLOCKED means a criterion could not be verified or a required check could not execute; it is
   never equivalent to PASS.
   ```

**Step 5d.3: Evaluate acceptance review result**

Parse the acceptance reviewer's output:
- Extract `Verdict` (PASS, FAIL, or BLOCKED)
- Extract acceptance criteria results
- Extract check results
- If `PASS`: Mark phase as `PASSED`. Move to the next phase.
- If `FAIL`: Leave `ACC_N` in progress and proceed to Step 5e (Feedback Loop).
- If `BLOCKED`: Do not create a code-fix task unless the blocker is caused by the implementation.
  Leave the review task `in_progress`, resolve the missing prerequisite or escalate to the user,
  then resume or replace the reviewer using the same still-open task ID. Only PASS completes it.

