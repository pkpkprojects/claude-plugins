#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILL_DIR="$ROOT/dev-flow/skills/dev-flow"
SKILL_MAIN="$SKILL_DIR/SKILL.md"
# Content assertions run against references only, so the core summary cannot mask lost text.
SKILL="$(mktemp)"
trap 'rm -f "$SKILL"' EXIT
cat "$SKILL_DIR"/references/*.md > "$SKILL"
LEGACY_COMMAND="$ROOT/dev-flow/commands/dev-flow.md"
ACCEPTANCE="$ROOT/dev-flow/agents/acceptance-reviewer.md"
LEGAL="$ROOT/dev-flow/agents/legal-reviewer.md"
PLUGIN="$ROOT/dev-flow/.claude-plugin/plugin.json"
MARKETPLACE="$ROOT/.claude-plugin/marketplace.json"

test ! -e "$LEGACY_COMMAND" || { echo "forbidden match: line 17"; exit 1; }
# Progressive disclosure: core stays small, every referenced file exists, frontmatter valid.
test "$(wc -l < "$SKILL_MAIN")" -lt 500
grep -q '^name: dev-flow$' "$SKILL_MAIN"
desc_len="$(sed -n 's/^description: "\(.*\)"$/\1/p' "$SKILL_MAIN" | head -1 | wc -c)"
test "$desc_len" -gt 1 -a "$desc_len" -le 1025
refs="$(grep -o 'references/[A-Za-z0-9._-]*\.md' "$SKILL_MAIN" | sort -u)"
test -n "$refs"
grep -q 'HARD RULE' "$SKILL_MAIN"
for r in $refs; do test -f "$SKILL_DIR/$r"; done
grep -q '^### Step 3.5a: Security Review of the Plan (Mandatory)$' "$SKILL"
grep -q 'Never claim security passed unless' "$SKILL"
grep -q '^### Step 5.0c: Task Lifecycle Contract$' "$SKILL"
for task_id in IMPL_N SEC_N LEG_N ACC_N RE_SEC_N RE_LEG_N RE_ACC_N; do
    grep -q "$task_id" "$SKILL"
done
grep -q 'TaskUpdate' "$LEGAL"
grep -q 'non-zero exit code stays FAIL' "$ACCEPTANCE"
grep -q 'PASS/FAIL/BLOCKED' "$ACCEPTANCE"
grep -q 'The assigned task is the acceptance contract' "$ACCEPTANCE"
grep -q 'Build a one-to-one evidence matrix' "$ACCEPTANCE"
grep -q 'EVERY acceptance criterion passes AND all applicable checks' "$ACCEPTANCE"
grep -q 'Acceptance criteria (verify every item independently): {acceptance_criteria}' "$SKILL"
grep -q 'Missing, ambiguous, or unverifiable criteria mean `BLOCKED`' "$SKILL"
grep -q '\*\*\[Criterion text\]\*\*: PASS | FAIL | BLOCKED' "$SKILL"
grep -q 'Acceptance criteria (copied verbatim from ACC_N): {acceptance_criteria}' "$SKILL"
grep -q 'LEGAL_REVIEW_APPLIES = LEGAL_CONFIG' "$SKILL"
test "$(grep -c 'LEGAL_REVIEW_APPLIES' "$SKILL")" -ge 6
! grep -q '^..Entry condition:.. .*LEGAL_CONFIG' "$SKILL" || { echo "forbidden match: line 45"; exit 1; }
grep -q 'Verdict: PASS | FAIL | BLOCKED' "$SKILL"
grep -q 'Extract .*Verdict.*PASS, FAIL, or BLOCKED' "$SKILL"
grep -q 'BLOCKED.*review remains' "$SKILL"
grep -q 'Only PASS completes it' "$SKILL"
grep -q 'mark a gate completed only on PASS' "$SKILL"
grep -q 'replacement acceptance gate is attached' "$SKILL"
grep -q 'complete superseded ACC_N' "$SKILL"
! grep -q 'commands/dev-flow.md' "$ROOT/dev-flow/README.md" || { echo "forbidden match: line 53"; exit 1; }

# Domain reviews: one shared gate, wired in consult, plan review, task graph, code review, re-review.
BILLING="$ROOT/dev-flow/agents/billing-reviewer.md"
grep -q '^### Step 2.3b: Load Domain Review Configuration$' "$SKILL"
grep -q '^### Step 3.2b: Specialist Consult (Conditional)$' "$SKILL"
grep -q '^### Step 3.5b: Domain Plan Reviews (Conditional)$' "$SKILL"
grep -q '^### Step 3.5d: Plan Review Round Exit$' "$SKILL"
grep -q 'Allow at most three rounds' "$SKILL"
grep -q '^### Step 5c.4: Domain Reviews (Conditional)$' "$SKILL"
# Parallel review round: all reviewers blocked only by REVIEW_BASE, acceptance (tests+gates) last, one exit.
grep -q '^### Step 5c.0: Parallel Review Round$' "$SKILL"
grep -q '^### Step 5c.8: Round Exit$' "$SKILL"
grep -q 'Wait for EVERY reviewer of the round' "$SKILL"
grep -q 'Wait for every domain review of the phase' "$SKILL"
grep -q 'addBlockedBy=\[REVIEW_BASE_N\])' "$SKILL"
grep -q 'RE_SEC_N, addBlockedBy=\[RE_REVIEW_BASE_N\])' "$SKILL"
grep -q 'RE_LEG_N, addBlockedBy=\[RE_REVIEW_BASE_N\])' "$SKILL"
grep -q 'RE_ACC_N, addBlockedBy=\[RE_SEC_N, all RE_DOM_N_\*' "$SKILL"
! grep -q 'If `PASS`: proceed to Step 5c.4' "$SKILL" || { echo "forbidden match: line 72"; exit 1; }
grep -q 'MAX_ITERATIONS = 2' "$SKILL"
grep -q '^### Step 5c.6: Legal Handoff Follow-up (Conditional)$' "$SKILL"
grep -q '^### Step 5c.7: UX Visual Review (Conditional)$' "$SKILL"
# Live verification: conditional predicate, local-only safety, verifier gets no implementer claims.
grep -q '^### Step 5b.5: Live Verification (Conditional)$' "$SKILL"
grep -q 'LIVE_VERIFY_WANTED' "$SKILL"
grep -q 'LIVE_VERIFY_RUNS' "$SKILL"
! grep -q 'LIVE_VERIFY_APPLIES' "$SKILL" || { echo "forbidden match: line 80"; exit 1; }
# Deadlock/bypass guards from the 1.10 review.
grep -q 'retired: BLOCKED, not PASS' "$SKILL"
grep -q 'Step 5e.0: Count the iteration' "$SKILL"
grep -q 'with NO `blockedBy`' "$SKILL"
grep -q 'RE_LEG_HANDOFF_N' "$SKILL"
grep -q 'LIVE_STATUS' "$SKILL"
grep -q 'other than `PASS`: SKIPPED' "$SKILL"
grep -q 'Never rebase or merge automatically' "$SKILL"
grep -q 'even when that domain review is disabled' "$SKILL"
grep -q 'sk_live_' "$SKILL"
grep -q '127.0.0.0/8' "$SKILL"
! grep -q '\*\.local\([^h]\|$\)' "$SKILL" || { echo "forbidden match: line 92"; exit 1; }
grep -q 'Never inline it into the shell command' "$SKILL"
grep -q 'Bug fix:' "$ROOT/dev-flow/agents/architect.md"
grep -q 'Skill' <(sed -n 5p "$ACCEPTANCE")
grep -q 'Do not read `phase-N-live.md`' "$ACCEPTANCE"
grep -q 'visual not verified' "$ROOT/dev-flow/agent-references/ux-designer/visual-review-mode.md"
for task_id in VER_N UXV_N RE_VER_N RE_UXV_N LEG_HANDOFF_N; do grep -q "$task_id" "$SKILL"; done
# No stale sequential/limit wording.
! grep -rq --exclude=validate-contract.sh 'Maximum 3 feedback\|maximum of 3 iterations\|NOT exceed 3 iterations' "$ROOT/dev-flow" || { echo "forbidden match: line 100"; exit 1; }
! grep -q 'after security, legal and domain reviews pass' "$SKILL" || { echo "forbidden match: line 101"; exit 1; }
! grep -q 'After security, legal and domain reviews pass' "$SKILL" || { echo "forbidden match: line 102"; exit 1; }
! grep -q 'After the implementer completes, dispatch a \*\*security-reviewer' "$SKILL" || { echo "forbidden match: line 103"; exit 1; }
grep -q 'PGOPTIONS' "$ROOT/dev-flow/templates/pipeline-config/default.yaml"
grep -q 'retired: user accepted/skipped, not PASS' "$SKILL"
grep -q 'Resume at Step 5e.0' "$SKILL"
grep -q 'live verification is SERIALIZED' "$SKILL"
grep -q "context.route('\*\*/\*'" "$SKILL"
grep -q 'TWO_SHOT_APPLIES` was true and the two-shot review did not run' "$SKILL"
grep -q 'Run this step AFTER Step 7.2a' "$SKILL"
grep -q 'subagent_type: Plan' "$SKILL"
grep -q 'orchestrator retirements listed in Step 5.0b' "$SKILL_MAIN"
grep -q 'OR phase.is_bugfix' "$SKILL"
grep -q 'LOCAL STACK ONLY' "$SKILL"
grep -q 'Direct database access (SQL) is READ ONLY' "$SKILL"
grep -q 'ONLY when the check returns zero rows' "$SKILL"
grep -q 'self_register needs a local mail sink' "$SKILL"
grep -q 'claims, not evidence' "$ROOT/dev-flow/agent-references/acceptance-reviewer/live-verification.md"
grep -q 'Live verify:' "$ROOT/dev-flow/agents/architect.md"
grep -q 'targeted first, fail fast' "$ACCEPTANCE"
grep -q 'computed-styles.json' "$ROOT/dev-flow/agent-references/ux-designer/visual-review-mode.md"
# Two-shot plan review with Fable fallback; auto-integration with mechanical needs-human triggers.
grep -q '^### Step 3.5e: Two-Shot Independent Plan Review (Conditional)$' "$SKILL"
grep -q 'codex login status' "$SKILL"
grep -q 'model: "fable"' "$SKILL"
grep -q 'Do NOT give it `ARCHITECT_PLAN`' "$SKILL"
grep -q 'Step 7.2a: Auto-integration check' "$SKILL"
grep -q 'needs_human_domains' "$SKILL"
grep -q 'needs_human_paths' "$SKILL"
grep -q 'invariants_paths' "$SKILL"
grep -q 'BILLING_REVIEWED' "$LEGAL"
grep -q 'stack` ∩ `project.stack`' "$SKILL"
test "$(grep -c 'domain_applies' "$SKILL")" -ge 5
# One predicate everywhere: planned files OR actual diff, never the diff alone.
grep -q 'always over that union' "$SKILL"
! grep -q 'domain_applies(domain, files' "$SKILL" || { echo "forbidden match: line 126"; exit 1; }
grep -q 'providers_exclude' "$SKILL"
grep -q 'Open legal handoffs and unresolved policy decisions' "$SKILL"
for pair in billing:Billing mobile:Mobile infra:Infra; do
    agent="${pair%%:*}-reviewer"; title="${pair##*:}"
    file="$ROOT/dev-flow/agents/$agent.md"
    grep -q "^name: $agent$" "$file"
    grep -q "^## $title Review: PASS | FAIL$" "$file"
    ! grep -q "^## $title Review — " "$file" || { echo "forbidden match: line 134"; exit 1; }
    grep -q 'Mode 0: Consult' "$file"
    grep -q 'TaskGet' "$file"
    grep -q 'enforce_policies' "$file"
    grep -q "dev-flow:$agent" "$SKILL"
done
grep -q 'Consult Mode' "$ROOT/dev-flow/agents/ux-designer.md"
grep -q 'Affected areas' "$ROOT/dev-flow/agents/architect.md"
grep -q 'owner: billing' "$BILLING"
# Checklists: schema, owners on shared checks, kind values, and every referenced check ID exists.
command -v python3 >/dev/null || { echo "python3 required"; exit 1; }
python3 -c 'import yaml' 2>/dev/null || { echo "PyYAML required: pip install pyyaml"; exit 1; }
python3 - "$ROOT/dev-flow" <<'PY'
import sys, glob, re, yaml
root = sys.argv[1]
files = glob.glob(root + "/review-checklists/*/*.yaml") + glob.glob(root + "/compliance/checklists/**/*.yaml", recursive=True)
ids = set()
for f in files:
    doc = yaml.safe_load(open(f))
    for c in doc["checks"]:
        missing = {"id", "question", "severity", "remediation"} - c.keys()
        assert not missing, f"{f}: {c.get('id')} missing {missing}"
        assert c["id"] not in ids, f"duplicate id {c['id']}"
        ids.add(c["id"])
        if "/review-checklists/" in f:
            assert c.get("kind") in ("rule", "policy"), f"{f}: {c['id']} kind must be rule|policy"
        if "subscriptions" in (doc.get("applies_when") or {}).get("extras", []):
            assert c.get("owner") in ("legal", "billing"), f"{f}: {c['id']} needs owner"
ref = re.compile(r"\b(?:BILL|STRIPE|STORE|RPSP|EUSUB|PLVAT|MOB-[A-Z]+|INFRA-[A-Z]+)-\d+\b")
for f in files + glob.glob(root + "/agents/*.md") + [root + "/skills/dev-flow/SKILL.md"] + glob.glob(root + "/skills/dev-flow/references/*.md"):
    for r in ref.findall(open(f).read()):
        assert r in ids, f"{f}: references unknown check {r}"
PY

# Agent context diet: agent cores stay small; situational detail lives in agent-references/ (outside agents/,
# which would register every file as an agent). Cap = 20000 bytes per agent file (largest core today ~20.1 KB = ux-designer; always-needed
# content is inlined, only conditional content (modes, UI/bugfix, overrides, rare cases) lives in refs).
AGENT_CAP=20000
for f in "$ROOT"/dev-flow/agents/*.md; do
    size="$(wc -c < "$f" | tr -d ' ')"
    test "$size" -le "$AGENT_CAP" || { echo "$f is $size bytes (> $AGENT_CAP): move detail to agent-references/"; exit 1; }
    for r in $(grep -o 'agent-references/[A-Za-z0-9_-]*/[A-Za-z0-9._-]*\.md' "$f" | sort -u); do
        test -f "$ROOT/dev-flow/$r" || { echo "$f references missing $r"; exit 1; }
    done
done
# No reference file may sit directly in agents/ (would be registered as an agent) and none may be orphaned.
for r in "$ROOT"/dev-flow/agent-references/*/*.md; do
    grep -q "agent-references/$(basename "$(dirname "$r")")/$(basename "$r")" "$ROOT/dev-flow/agents/$(basename "$(dirname "$r")").md" \
        || { echo "orphan reference $r"; exit 1; }
done

# Agent references dir delivery: core invariant, every dispatch site, agents' fallback, parsed-output MUSTs.
grep -q 'Agent references dir' "$ROOT/dev-flow/skills/dev-flow/SKILL.md" || { echo "SKILL.md core lacks the refs-dir MUST"; exit 1; }
grep -q 'FIRST line of EVERY' "$ROOT/dev-flow/skills/dev-flow/SKILL.md" || { echo "SKILL.md core lacks FIRST-line rule"; exit 1; }
test "$(wc -l < "$ROOT/dev-flow/skills/dev-flow/SKILL.md")" -le 100 || { echo "SKILL.md core > 100 lines"; exit 1; }
! grep -rn 'CLAUDE_PLUGIN_ROOT' "$ROOT"/dev-flow/skills "$ROOT"/dev-flow/commands "$ROOT"/dev-flow/agents || { echo "CLAUDE_PLUGIN_ROOT must not appear in prose"; exit 1; }
for t in "$ROOT"/dev-flow/skills/dev-flow/prompts/*-prompt.md; do
    grep -q 'Agent references dir: {{agent_refs_dir}}' "$t" || { echo "$t lacks Agent references dir"; exit 1; }
done
python3 - "$ROOT/dev-flow" <<'PY'
import glob, re, sys
root = sys.argv[1]
n = 0
for f in glob.glob(root + "/skills/dev-flow/references/*.md") + glob.glob(root + "/commands/*.md"):
    lines = open(f).read().split("\n")
    for i, l in enumerate(lines):
        if re.search(r"[Pp]rompt (?:to \w+ )?must include.*[:*]\s*$", l):
            n += 1
            assert "Agent references dir" in "\n".join(lines[i:i + 4]), f"{f}:{i+1}: dispatch list lacks 'Agent references dir'"
assert n >= 12, f"expected >=12 dispatch lists, found {n}"
for f in glob.glob(root + "/agents/*.md"):
    l11 = open(f).read().split("\n")[10]
    for needle in ('Agent references dir:', '"**/agent-references/', '$HOME/.claude/plugins', 'core rules only'):
        assert needle in l11, f"{f}: line 11 lacks {needle}"
musts = {
  "documentation-maintainer": ["## Documentation Update: UPDATED", "NO_CHANGES"],
  "pm": ["## Final Pipeline Report", "Overall Status"],
  "architect": ["## Implementation Plan:", "#### Phase N:", "UI work required", "docs_hint"],
  "implementer": ["bugfix_red_green_proof", "is_bugfix"],
  "acceptance-reviewer": ["bugfix_red_green_proof", "is_bugfix"],
}
for a, needles in musts.items():
    t = open(f"{root}/agents/{a}.md").read()
    for needle in needles:
        assert needle in t, f"agents/{a}.md core lacks parsed string {needle!r}"
for a in ("legal-reviewer", "billing-reviewer", "mobile-reviewer", "infra-reviewer"):
    assert "Verdict: PASS" in open(f"{root}/agents/{a}.md").read(), f"{a} lacks Verdict line"
PY

# Output discipline: comms block in all agents, smallest-change block in implementer, ADHD-friendly user output in SKILL.md.
for f in "$ROOT"/dev-flow/agents/*.md; do
    grep -q '^## Comms discipline$' "$f" || { echo "$f lacks Comms discipline"; exit 1; }
    grep -q 'answer/verdict first, then evidence' "$f" || { echo "$f comms lacks verdict-first rule"; exit 1; }
    grep -q 'Never shorten verdict keywords or orchestrator-parsed headings' "$f" || { echo "$f comms lacks keyword guard"; exit 1; }
    grep -q 'irreversible/destructive-action warnings' "$f" || { echo "$f comms lacks full-sentence exemption"; exit 1; }
    test "$(awk '/^## Comms discipline$/{f=1;next} f&&/^## /{exit} f&&NF' "$f" | wc -l)" -le 8 || { echo "$f Comms block > 8 lines"; exit 1; }
done
for a in security legal billing infra mobile; do
    grep -q 'path:line: severity: problem. fix.' "$ROOT/dev-flow/agents/$a-reviewer.md" || { echo "$a-reviewer lacks finding format"; exit 1; }
done
IMPL="$ROOT/dev-flow/agents/implementer.md"
grep -q '^## Smallest complete change$' "$IMPL"
grep -q 'shortcut: <limit>, <when to upgrade>' "$IMPL"
grep -q 'what was skipped or not checked' "$IMPL"
grep -q 'TDD rules (Core Philosophy) stay intact and win on any conflict' "$IMPL"
test "$(awk '/^## Smallest complete change$/{f=1;next} f&&/^## /{exit} f&&NF' "$IMPL" | wc -l)" -le 8

# Context contract (minimum context per agent, mechanical filtering, evidence for PM).
REF10="$SKILL_DIR/references/10-agent-dispatch-and-flow.md"
PROMPTS="$SKILL_DIR/prompts"
grep -q '^## Context Contract (single source of truth)$' "$REF10" || { echo "contract table missing"; exit 1; }
for row in architect ux-designer implementer 'security-reviewer (code)' 'security-reviewer (plan)' acceptance-reviewer live-verifier ux-visual-reviewer legal-reviewer 'billing/mobile/infra reviewers' documentation-maintainer devops-monitor pm; do
    grep -qF "| $row |" "$REF10" || { echo "contract row missing: $row"; exit 1; }
done
grep -q 'Context Contract' "$SKILL_MAIN" || { echo "SKILL.md lacks contract pointer"; exit 1; }
grep -q 'return `BLOCKED` listing exactly' "$REF10" || grep -q 'returns `BLOCKED` listing exactly' "$REF10" || { echo "contract lacks BLOCKED rule"; exit 1; }
# Independent reviewers: diff by range, never implementer report/self-report inputs.
for f in "$PROMPTS/acceptance-prompt.md" "$PROMPTS/security-prompt.md"; do
    grep -q '{{diff_range}}' "$f" || { echo "$f lacks diff_range placeholder"; exit 1; }
    ! grep -qiE '\{\{[a-z_]*(implementer|self_?report|impl_report)[a-z_]*\}\}' "$f" || { echo "$f has implementer report placeholder"; exit 1; }
    ! grep -q '{{git_diff}}' "$f" || { echo "$f pastes diff"; exit 1; }
done
python3 - "$SKILL_DIR/references/06-review-gates.md" <<'PY2'
import re, sys
t = open(sys.argv[1]).read()
for name, start in (("security", "**Step 5c.2: Dispatch security-reviewer**"), ("acceptance", "**Step 5d.2: Dispatch acceptance-reviewer**")):
    blk = t[t.index(start):]
    blk = blk[:blk.index("**Step 5", 10)]
    assert "DIFF_RANGE" in blk, f"{name} dispatch lacks DIFF_RANGE"
    assert "Do NOT include the implementer" in blk, f"{name} dispatch lacks implementer exclusion"
    assert "The complete diff" not in blk and "complete diff output" not in blk.lower(), f"{name} dispatch pastes diff"
PY2
grep -q 'may Read any repo path' "$SKILL_DIR/references/06-review-gates.md" || { echo "legal dispatch lacks repo-read permission"; exit 1; }
grep -q 'must return `BLOCKED`' "$SKILL_DIR/references/06-review-gates.md" || { echo "legal dispatch lacks BLOCKED rule"; exit 1; }
grep -q 'domain-filtered path list' "$SKILL_DIR/references/06-review-gates.md" || { echo "domain dispatch not path-filtered"; exit 1; }
for a in acceptance security legal billing mobile infra; do
    grep -q '^## Context contract$' "$ROOT/dev-flow/agents/$a-reviewer.md" || { echo "$a-reviewer lacks Context contract"; exit 1; }
done
# PM evidence requirement (core + prompt + dispatch).
grep -q 'Missing or unverifiable' "$ROOT/dev-flow/agents/pm.md" || { echo "pm core lacks evidence rule"; exit 1; }
grep -q 'per-criterion evidence' "$ROOT/dev-flow/agents/pm.md" || { echo "pm core lacks criterion matrix"; exit 1; }
grep -q 'EVIDENCE RULE' "$PROMPTS/pm-prompt.md" || { echo "pm prompt lacks EVIDENCE RULE"; exit 1; }
grep -q '{{acceptance_evidence}}' "$PROMPTS/pm-prompt.md" || { echo "pm prompt lacks evidence placeholder"; exit 1; }
grep -q 'Missing or unverifiable evidence is BLOCKED, never PASS' "$SKILL_DIR/references/08-docs-pm-completion.md" || { echo "PM dispatch lacks evidence rule"; exit 1; }
grep -q '^## Final Pipeline Report$' "$SKILL_DIR/references/08-docs-pm-completion.md" || grep -q '## Final Pipeline Report' "$SKILL_DIR/references/08-docs-pm-completion.md"

plugin_version="$(jq -r '.version' "$PLUGIN")"
marketplace_version="$(jq -r '.plugins[] | select(.name == "dev-flow") | .version' "$MARKETPLACE")"
test "$plugin_version" = "$marketplace_version"

grep -q '^### Acceptance Criteria$' "$ROOT/dev-flow/agents/acceptance-reviewer.md" || { echo "acceptance agent lacks evidence matrix section"; exit 1; }
for f in "$ROOT/dev-flow/agents/acceptance-reviewer.md" "$SKILL_DIR/prompts/acceptance-prompt.md" "$SKILL_DIR/references/06-review-gates.md"; do
    grep -q 'Exit code\|exit code' "$f" && grep -q 'last ~10 lines' "$f" || { echo "$f lacks evidence matrix fields"; exit 1; }
done
grep -q 'Acceptance Criteria` section' "$SKILL_DIR/references/08-docs-pm-completion.md" || { echo "08 lacks matrix pointer"; exit 1; }
grep -q 'Acceptance Criteria` ' "$ROOT/dev-flow/agents/pm.md" || { echo "pm lacks matrix pointer"; exit 1; }
grep -q 'FAST command' "$SKILL_DIR/references/08-docs-pm-completion.md" || { echo "08 lacks fast-only spot-check"; exit 1; }
grep -q 'ASK THE USER' "$SKILL_DIR/references/06-review-gates.md" || { echo "06 lacks ask-user on missing PHASE_BASE"; exit 1; }
! grep -q 'git log --oneline -20' "$SKILL_DIR/references/06-review-gates.md" || { echo "06 has git log heuristic"; exit 1; }
grep -q -- '-- <files_to_touch of that slot/phase>' "$REF10" || { echo "contract lacks path-scoped DIFF_RANGE"; exit 1; }
grep -q 'sub-project path' "$REF10" || { echo "contract lacks monorepo scope"; exit 1; }
grep -q 'header of `phase-N-implementation.md`' "$REF10" || { echo "contract lacks PHASE_BASE persistence"; exit 1; }
grep -q 'authz middleware' "$ROOT/dev-flow/agents/security-reviewer.md" || { echo "security agent lacks caller/authz grep"; exit 1; }
grep -q 'authz middleware' "$SKILL_DIR/prompts/security-prompt.md" || { echo "security prompt lacks caller/authz grep"; exit 1; }
grep -q 'git diff {start_commit}..HEAD -- <legal globs>' "$REF10" || { echo "contract lacks legal final pass"; exit 1; }
grep -q 'git diff {start_commit}..HEAD -- <legal globs>' "$SKILL_DIR/references/06-review-gates.md" || { echo "06 lacks legal final pass"; exit 1; }
grep -q 'git diff {start_commit}..HEAD -- <legal globs>' "$ROOT/dev-flow/agents/legal-reviewer.md" || { echo "legal agent lacks final pass"; exit 1; }
grep -q 'final_pass_globs' "$ROOT/dev-flow/README.md" || { echo "README lacks final_pass_globs"; exit 1; }
grep -q 'single intentional exception' "$REF10" || { echo "contract lacks legal handoff exception"; exit 1; }
for a in billing mobile infra; do
    grep -q 'git diff --name-only DIFF_RANGE' "$ROOT/dev-flow/agents/$a-reviewer.md" || { echo "$a lacks names-only list"; exit 1; }
done
grep -q 'names-only list' "$REF10" || { echo "contract lacks names-only list"; exit 1; }
grep -q 'Do NOT read reviewer/implementer reports' "$ROOT/dev-flow/agents/documentation-maintainer.md" || { echo "docs agent lacks no-reports rule"; exit 1; }
grep -q 'not to read `phase-N-implementation.md`' "$SKILL_DIR/references/08-docs-pm-completion.md" || { echo "08 docs dispatch lacks no-reports rule"; exit 1; }
echo "dev-flow contract: PASS ($plugin_version)"
