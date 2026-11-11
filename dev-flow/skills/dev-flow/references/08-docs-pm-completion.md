## 5.5. Documentation Maintenance (Conditional)

After ALL implementation phases are complete (or skipped/escalated), and BEFORE PM oversight, run the documentation maintenance step if the architect flagged it.

### Step 5.5.1: Check Documentation Flag

Read the `APPROVED_PLAN` and check the `docs_update_needed` field.

- If `docs_update_needed: false` (or not present): **Skip this phase entirely.** Proceed to Phase 6.
- If `docs_update_needed: true`: Continue to Step 5.5.2.

### Step 5.5.2: Gather Documentation Context

1. **Resolve cumulative range**: `{start_commit}..HEAD` (SHAs). Verify with `git diff --stat {start_commit}..HEAD`; do not paste the diff.
2. **Extract docs hint**: Pull the `docs_hint` field from `APPROVED_PLAN`.
3. **Inventory existing docs**: Use `Glob` to list all files in the project's documentation directory (default: `docs/`; check `RESOLVED_CONFIG` for `docs.path` override).

### Step 5.5.3: Dispatch Documentation Maintainer

Spawn a documentation-maintainer agent as a team member:

```
Tool: Agent
subagent_type: dev-flow:documentation-maintainer
name: "documentation-maintainer"
run_in_background: true
model: RESOLVED_CONFIG.agents.documentation-maintainer.model (default: sonnet)
```

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).

1. **Role assignment**: "You are the documentation-maintainer agent in PIPELINE MODE."

2. **Full documentation-maintainer agent prompt**: Copy the complete agent prompt inline (do NOT reference the file path).

3. **Diff scope**: the range `{start_commit}..HEAD` (the agent runs `git diff` itself). No implementer or reviewer reports: tell it explicitly not to read `phase-N-implementation.md` or any `{SESSION_DIR}/reviews/` artifact.

4. **Plan headings to reflect**: the `docs_hint` value and the phase titles from the plan, verbatim.

5. **Project configuration**: `docs.path` and the docs-relevant keys of `RESOLVED_CONFIG` (full YAML when unsure).

6. **Existing docs inventory**: List of all files found in the docs directory.

7. **Extra instructions**: The value of `agents.documentation-maintainer.extra_instructions` from config (if present).

8. **Explicit instruction**:
   ```
   Analyze the diff and architect's hint. Update, create, or remove documentation as needed.
   Focus ONLY on areas affected by the implementation changes.
   Check and fix stale code comments in changed files.
   Ensure edge cases in changed code are documented (code comments for internal, docs for external).
   Add Mermaid diagrams where they add value.
   Commit your documentation changes.
   Report your changes in the standard documentation update format.
   ```

### Step 5.5.4: Evaluate Documentation Report

Parse the documentation-maintainer's report:
- Extract `Documentation Update: UPDATED` or `Documentation Update: NO_CHANGES`
- Log the report for inclusion in the PM's final report.
- **This step does NOT produce PASS/FAIL.** Documentation maintenance is best-effort; it does not block the pipeline.

Proceed to Phase 6.

---

## 6. PM Oversight (Continuous)

After ALL phases are complete (or skipped/escalated), the PM agent performs a final verification.

### Step 6.1: Compile Phase Summary

Build a summary document covering all phases:

```markdown
## Pipeline Execution Summary

### Phases:
| # | Title | Status | Iterations | Notes |
|---|-------|--------|-----------|-------|
| 1 | ... | PASSED | 1 | ... |
| 2 | ... | PASSED | 2 | Fixed auth issue |
| 3 | ... | SKIPPED | - | User chose to skip |

### All Commits:
{Output of: git log --oneline from pipeline start to now}

### Known Issues:
{Any issues accepted by user during escalation}

### Legal Compliance Status:
- Legal review enabled: Yes/No
- Jurisdictions: {list}
- Overall verdict: PASS/FAIL
- Critical findings: {N}
- Acknowledged overrides: {N}

### Domain Review Status:
- Per domain (billing / mobile / infra): enabled Yes/No, phases reviewed {N}, verdict PASS/FAIL, critical findings {N}, acknowledged overrides {N}
- Open policy decisions and legal handoffs: {list or "none"}

### Documentation Status:
- Documentation update requested: Yes/No
- Documentation update result: UPDATED/NO_CHANGES/SKIPPED
- Files created: {N}
- Files updated: {N}
- Diagrams added: {N}
- Edge cases documented: {N}
```

### Step 6.2: Dispatch PM Agent

Create a PM agent as a team member:

```
Tool: Agent
subagent_type: dev-flow:pm
name: "pm"
```

**Prompt must include ALL of the following inline:**

0. **First line**: `Agent references dir: <abs path>` (SKILL.md invariant 8).

1. **Role assignment**: "You are the PM agent. Produce a final verification report for the completed pipeline."

2. **Evidence package** (the PM gets EVIDENCE, not just statuses, and NO code/diffs). Build it from
   session artifacts, copying verbatim; the Step 6.1 summary table is context only:
   - For every gate (live verification, security, legal, each domain, UX visual, acceptance; plus the two-shot outcome) of every phase: verdict + the path of
     the gate artifact (`{SESSION_DIR}/reviews/phase-N-*.md`).
   - For acceptance: the `### Acceptance Criteria` section (the evidence matrix: criterion, verdict,
     command, exit code, output tail, file:line) copied VERBATIM from the acceptance artifact; never
     composed by the orchestrator. Missing section = BLOCKED.
   - Test/lint/build runs (command, exit code, output tail) as recorded by the gates.
   - Commit SHAs of the pipeline (`git log --oneline {start_commit}..HEAD`), including the separate
     RED and GREEN commits for bug-fix phases.
   - The Step 6.1 phase summary.

3. **Project configuration**: Full `RESOLVED_CONFIG` serialized as YAML.

4. **Verification commands**: Extract from RESOLVED_CHECKS:
   - Test command (from `tests_pass` check)
   - Lint command (from `lint_passes` check)

5. **Extra instructions**: The value of `agents.pm.extra_instructions` from config.

6. **Verification instruction**:
   ```
   Perform final verification:
   1. Run the test command: {test_command}
      - Report: total tests, passed, failed, skipped
   2. Run the lint command: {lint_command}
      - Report: total issues, errors, warnings
   3. Check for remaining security concerns:
      - Run: git diff {start_commit}..HEAD
      - Scan for obvious security issues (hardcoded secrets, debug code, TODO/FIXME related to security)
   4. Verify all acceptance criteria from all PASSED phases are met.
   5. Include documentation status from Phase 5.5 in the report.
   6. EVIDENCE RULE: for every gate (live verification, security, legal, domain, UX visual, acceptance) require the verdict AND a
      readable gate artifact path; for acceptance require the per-criterion evidence matrix; for test,
      lint and build require command, exit code and output tail; require commit SHAs (RED/GREEN for
      bug fixes). Missing or unverifiable evidence is BLOCKED, never PASS. Spot-check at least one
      listed FAST command (re-run it; never re-run slow e2e) or listed artifact (read it) and say which.
   ```

7. **Skill reference**: "Use the `superpowers:verification-before-completion` skill to ensure thorough verification."

8. **Documentation report**: If Phase 5.5 ran, include the documentation-maintainer's report verbatim. If Phase 5.5 was skipped (docs_update_needed: false), note "Documentation update: SKIPPED (not requested by architect)".

9. **Report format instruction**:
   ```
   Produce your report in this exact format:

   ## Final Pipeline Report

   **Overall Status: PASS | FAIL | PASS WITH WARNINGS**

   ### Test Results
   - Command: {test_command}
   - Result: PASS | FAIL
   - Details: {X passed, Y failed, Z skipped}

   ### Lint Results
   - Command: {lint_command}
   - Result: PASS | FAIL
   - Details: {X errors, Y warnings}

   ### Security Scan
   - Result: CLEAN | CONCERNS FOUND
   - Details: {findings if any}

   ### Phase Verification
   {For each phase: status and whether acceptance criteria are confirmed}

   ### Evidence Review
   {Per gate: verdict + artifact path + OK | MISSING | UNVERIFIABLE (MISSING/UNVERIFIABLE = BLOCKED);
   spot-check performed: the command re-run or artifact read}

   ### Documentation Status
   - Documentation update requested: Yes / No
   - Status: UPDATED / NO_CHANGES / SKIPPED
   - Files created: {N} (list if any)
   - Files updated: {N} (list if any)
   - Diagrams added: {N}
   - Edge cases documented: {N}

   ### Recommendations
   - {Any non-blocking recommendations for future work}
   - {Technical debt observations}
   - {Suggested follow-up tasks}

   ### Summary
   {2-3 sentence executive summary of what was built and its quality}
   ```

### Step 6.3: Evaluate PM Report

Parse the PM's report:
- Extract `Overall Status`
- Extract test results, lint results, security scan
- If `PASS` or `PASS WITH WARNINGS`: proceed to Completion.
- If `FAIL`: present the failures to the user for decision.

---

## 7. Completion

### Step 7.0: Preserve Valuable Reports

Run this step AFTER Step 7.2a. When 7.2a auto-integrated, do not ask: keep the reports in the session
dir and list their paths in the final report (legal reports are copied to `docs/` only when a human
is already being asked).

For each report in `{SESSION_DIR}/reports/` (legal review, PM report, etc.):

1. The orchestrator evaluates if the report has lasting value (legal compliance reports always qualify; PM reports qualify if they contain accepted risks or recommendations).
2. If the report may be valuable, ask the user via `AskUserQuestion`:
   ```
   Report saved: {SESSION_DIR}/reports/{filename}
   
   Would you like to preserve this report permanently in docs/?
   1. Yes — save to docs/{filename} and commit
   2. No — it will be cleaned up with the session
   ```
3. If yes: copy to `docs/` (or project's configured docs path), then `git add` and `git commit`.
4. If no: leave in `{SESSION_DIR}/reports/`, cleaned up at pipeline end.

### Step 7.1: Present Final Report

Display the PM's final report to the user. Include:
- The full report text
- A list of all commits made during the pipeline
- Any warnings or known issues
- Legal compliance report path (if legal review was enabled)
- Domain review verdicts per phase, with report paths
- Paths of the reports in `{SESSION_DIR}/reports/`. When auto-integration skips Step 7.0, nothing is
  copied to `docs/`, so these paths are the only pointer to the reports.
- Live verification status per WANTED phase (`LIVE_STATUS`: PASS / SKIPPED reason / BLOCKED reason)
  and the two-shot outcome (engine or skipped)
- **Open legal handoffs and unresolved policy decisions**, as their own list — every "Handoff to
  legal-reviewer" line no legal review covered, and every "Decisions needed" row still unanswered

### Step 7.2: Determine Next Steps

**Step 7.2a: Auto-integration check (before asking anything)**

Compute `NEEDS_HUMAN`. It is true when ANY of these holds (all mechanical, no judgement):
- `integration.auto` is not true;
- the PM status is not `PASS` (warnings, FAIL, or any BLOCKED anywhere);
- any phase was escalated or accepted with known issues (Step 5e.5), or a gate was skipped;
- any phase has `LIVE_VERIFY_WANTED` true and `LIVE_STATUS` other than `PASS`: SKIPPED (not configured
  or consent refused) or BLOCKED;
- the UX visual review reported "visual not verified" (no live evidence) for a UI phase AND no later
  phase's live verification captured an evidence pack. The final-phase verifier of a multi-phase plan
  computes `ui_touched` and its evidence pack over `{start_commit}..HEAD`, so it covers earlier
  phases' screens;
- `TWO_SHOT_APPLIES` was true and the two-shot review did not run (no engine);
- a domain in `integration.needs_human_domains` applied to any phase (default: billing, infra). Evaluate
  the domain's `triggers` against the diff even when that domain review is disabled. When the domain
  has no config at all, use the built-in default triggers (billing: `**/billing/**`, `**/*payment*`,
  `**/*subscription*`, `**/*invoice*`, `**/*stripe*`, `**/*checkout*`; infra: `**/Dockerfile*`,
  `**/docker-compose*`, `**/*.nomad*`, `**/*.hcl`, `.github/workflows/**`, `**/migrations/**`,
  `**/terraform/**`, `**/ansible/**`, `**/k8s/**`, `**/helm/**`);
- `git diff --name-only {start_commit}..HEAD` matches any `integration.needs_human_paths` glob;
- legal review reported any NON-COMPLIANT or NEEDS REVIEW finding, open legal handoffs, or
  unanswered "Decisions needed".

If `NEEDS_HUMAN` is false, integrate WITHOUT asking, per `integration.method`:
- `commit`: commits stay on the current branch. Nothing else to do.
- `merge-to-main`: when on a feature branch or worktree, `git merge --ff-only` it into main. If the
  fast-forward fails, set `NEEDS_HUMAN`. Never rebase or merge automatically: that would integrate
  commits that differ from the reviewed and tested ones.
- `pr`: push the FEATURE branch (never main) and open the PR via `superpowers:finishing-a-development-branch`.
  This push is part of `pr` and is not governed by `integration.push`. On the current default branch, set
  `NEEDS_HUMAN` instead.

Push only when `integration.push: true` OR `PUSH_REQUESTED` (the user explicitly asked in this task).
Pushing to main can trigger a CD deploy. Without either, never push; say "not pushed" in the report. Then report:
"Integrated automatically (<method>; pushed: yes/no). Reason no human needed: all gates PASS, no
needs-human trigger." Skip the PASS menu below and go to Step 7.3.

If `NEEDS_HUMAN` is true, state which trigger(s) fired, in one line each, then run Step 7.0, then the menu below.

Based on the PM report status:

**If PASS:**
```
Pipeline complete! All phases passed review and final verification.

[PM Report Summary]

Would you like to:
1. Create a PR / finish the branch (invoke /dev-flow:finish)
2. Continue with additional work
3. Done - no further action needed
```

**If PASS WITH WARNINGS:**
```
Pipeline complete with warnings.

[PM Report Summary]
[List of warnings]

Would you like to:
1. Address the warnings before finishing
2. Accept warnings and create a PR (invoke /dev-flow:finish)
3. Continue with additional work
4. Done - no further action needed
```

**If FAIL:**
```
Pipeline completed but final verification found issues:

[PM Report - failure details]

Would you like to:
1. Re-run implementation for the failing areas
2. Manually fix the issues
3. Accept the current state as-is
```

### Step 7.3: Shutdown Team

Before handling user response, gracefully shut down the implementation team:

1. For each name in `PIPELINE_STATE.active_agents`, send:
   ```
   SendMessage(to="{agent-name}", message={"type": "shutdown_request", "reason": "Pipeline complete"})
   ```
2. Wait for shutdown confirmations, then clear `active_agents`.
3. Clean up the shared task list — for every task this pipeline created that is still `pending`
   or `in_progress`, call `TaskUpdate(taskId=..., status="deleted")`. Leftover tasks would be
   picked up by unrelated agents later in the same session.

   > There is no team teardown call — the session's implicit team has no lifecycle to manage.
   > Shutting down the agents and clearing the task list IS the teardown.

### Step 7.4: Clean Up Session

Remove the session's runtime directory:

```bash
rm -rf {SESSION_DIR}
```

All reports the user chose to preserve were already copied to `docs/` in Step 7.0. This cleanup ensures no stale artifacts accumulate.

### Step 7.5: Handle User Response

- **Create PR / finish branch**: Invoke the `superpowers:finishing-a-development-branch` skill. This handles branch management, PR creation, and any final cleanup.
- **Address warnings**: Identify the specific phases that need rework. Create a new team (Step 5.0) and re-enter the Implementation Loop (Phase 5) for those phases only.
- **Re-run implementation**: Identify failing areas, create targeted fix phases. Create a new team and re-enter Phase 5.
- **Continue**: Ask for new input and start from Phase 1 (preserving the current config and state).
- **Done**: Thank the user and end the pipeline.

---

