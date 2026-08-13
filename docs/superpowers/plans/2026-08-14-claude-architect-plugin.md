# claude-architect Plugin Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the claude-architect Claude Code plugin — an AI Solution Architecture designer + 7-specialist review board implementing the approved spec at `docs/superpowers/specs/2026-08-13-claude-architect-plugin-design.md`.

**Architecture:** Three layers sharing one knowledge base: an auto-triggering skill (inline guidance), a `solution-architect` designer agent, and a review board of 7 parallel `domain-reviewer` instances plus `finding-verifier` adversarial checks. Two commands orchestrate the pipelines. All domain knowledge lives in 7 reference files; a shared `board-procedure.md` keeps the review pipeline DRY between the two commands.

**Tech Stack:** Claude Code plugin format (markdown + JSON only). Validation via a bash script using `bun -e` for JSON parsing. No runtime code.

## Global Constraints

Copied from the spec — every task implicitly includes these:

- Save directory for plugin outputs: `./doc/plans/` (SINGULAR `doc` — user-specified). Filenames `YYYY-MM-DD-<slug>-review.md` / `YYYY-MM-DD-<slug>-architecture.md`, slug = short kebab-case from target filename or problem statement; same-day duplicate gets `-2` suffix.
- NOTHING is saved without an explicit user approval gate.
- Severity: HIGH = outage/breach/runaway cost/compliance violation/user harm in production, or a domain red-flag match. MEDIUM = materially degrades quality/cost/velocity, or stated objective unaddressed with no mitigation. LOW = improvement opportunity, limited blast radius.
- Verdict: APPROVE (no HIGHs, avg ≥ 7) · APPROVE WITH CONDITIONS (no HIGHs, avg ≥ 5) · REVISE (any HIGH, or avg < 5).
- Design revision loop: max 2 rounds, exit early at zero HIGHs; leftovers listed in the doc's Risks section.
- Agents NEVER have a `model:` frontmatter field (inherit session model).
- All intra-plugin path references in agents/commands use `${CLAUDE_PLUGIN_ROOT}`.
- kebab-case for every file and directory name.
- Never use npm/npx/pnpm/bunx anywhere (scripts, docs, README examples). `bun` is allowed.
- Commits: Conventional Commits format, each ending with `Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>`.
- Working directory for all commands: repo root `/Users/carrickcheah/Project/root_ai/claude-architect`.
- Deviation from spec (approved rationale): one shared file `skills/ai-solution-architecture/references/board-procedure.md` holds the review-board pipeline used by BOTH commands (DRY); spec's file tree is otherwise unchanged.

## File Structure (final)

```
.claude-plugin/plugin.json            Task 1
.claude-plugin/marketplace.json       Task 1
scripts/validate-structure.sh         Task 1
skills/ai-solution-architecture/
  SKILL.md                            Task 11
  references/
    domain-1-solution-design.md       Task 4
    domain-2-models-prompting.md      Task 5
    domain-3-integration.md           Task 6
    domain-4-evaluation.md            Task 7
    domain-5-governance.md            Task 8
    domain-6-stakeholder.md           Task 9
    domain-7-developer-productivity.md Task 9
    board-procedure.md                Task 10
    templates/
      discovery-questions.md          Task 2
      adr.md                          Task 2
      architecture-doc.md             Task 3
      review-report.md                Task 3
agents/solution-architect.md          Task 12
agents/domain-reviewer.md             Task 13
agents/finding-verifier.md            Task 14
commands/review.md                    Task 15
commands/design.md                    Task 16
README.md                             Task 17
tests/fixtures/flawed-architecture.md Task 17
```

---

### Task 1: Scaffold, manifest, marketplace entry, validator script

**Files:**
- Create: `.claude-plugin/plugin.json`
- Create: `.claude-plugin/marketplace.json`
- Create: `scripts/validate-structure.sh`

**Interfaces:**
- Produces: `scripts/validate-structure.sh` — run as `bash scripts/validate-structure.sh`; exits 0 on pass, 1 on failure with messages. Every later task runs this as its test.

- [ ] **Step 1: Write `.claude-plugin/plugin.json`**

```json
{
  "name": "claude-architect",
  "version": "0.1.0",
  "description": "AI Solution Architecture designer and review board: designs model-based solutions through structured discovery and reviews architectures against 7 domains / 38 objectives with Well-Architected style scored reports",
  "author": {
    "name": "Carrick Cheah",
    "email": "carrick.cheah@green-methods.com"
  },
  "license": "MIT",
  "keywords": ["architecture", "ai-solutions", "review", "well-architected", "design", "rag", "agents"]
}
```

- [ ] **Step 2: Write `.claude-plugin/marketplace.json`**

```json
{
  "name": "claude-architect-marketplace",
  "owner": {
    "name": "Carrick Cheah",
    "email": "carrick.cheah@green-methods.com"
  },
  "plugins": [
    {
      "name": "claude-architect",
      "source": "./",
      "description": "AI Solution Architecture designer and review board"
    }
  ]
}
```

- [ ] **Step 3: Write `scripts/validate-structure.sh`**

```bash
#!/usr/bin/env bash
# Structural validation for the claude-architect plugin.
# Checks only components that exist, so it passes at every build stage.
set -u
fail=0
err() { echo "FAIL: $1"; fail=1; }
ok()  { echo "  ok: $1"; }

# 1. Manifest exists and is valid JSON with required name field
if [ -f .claude-plugin/plugin.json ]; then
  bun -e 'const m=JSON.parse(require("fs").readFileSync(".claude-plugin/plugin.json","utf8")); if(m.name!=="claude-architect") process.exit(1)' \
    && ok "plugin.json valid" || err "plugin.json invalid JSON or wrong name"
else
  err "missing .claude-plugin/plugin.json"
fi

# 2. marketplace.json valid if present
if [ -f .claude-plugin/marketplace.json ]; then
  bun -e 'JSON.parse(require("fs").readFileSync(".claude-plugin/marketplace.json","utf8"))' \
    && ok "marketplace.json valid" || err "marketplace.json invalid JSON"
fi

# 3. Every agent has frontmatter with name: and description:
if [ -d agents ]; then
  for f in agents/*.md; do
    [ -e "$f" ] || continue
    head -1 "$f" | grep -q '^---$' || err "$f: missing frontmatter"
    grep -q '^name:' "$f" || err "$f: missing name:"
    grep -q '^description:' "$f" || err "$f: missing description:"
    grep -q '^model:' "$f" && err "$f: must NOT pin model:"
    ok "$f"
  done
fi

# 4. Every command has description: frontmatter
if [ -d commands ]; then
  for f in commands/*.md; do
    [ -e "$f" ] || continue
    head -1 "$f" | grep -q '^---$' || err "$f: missing frontmatter"
    grep -q '^description:' "$f" || err "$f: missing description:"
    ok "$f"
  done
fi

# 5. SKILL.md has name: and description:
if [ -f skills/ai-solution-architecture/SKILL.md ]; then
  grep -q '^name:' skills/ai-solution-architecture/SKILL.md || err "SKILL.md missing name:"
  grep -q '^description:' skills/ai-solution-architecture/SKILL.md || err "SKILL.md missing description:"
  ok "SKILL.md"
fi

# 6. Domain files: expected objective counts (## headings minus the title)
declare -A counts=( [1]=6 [2]=5 [3]=8 [4]=6 [5]=5 [6]=5 [7]=3 )
names=( "" "solution-design" "models-prompting" "integration" "evaluation" "governance" "stakeholder" "developer-productivity" )
for n in 1 2 3 4 5 6 7; do
  f="skills/ai-solution-architecture/references/domain-$n-${names[$n]}.md"
  if [ -f "$f" ]; then
    c=$(grep -c '^## ' "$f")
    [ "$c" -eq "${counts[$n]}" ] && ok "$f ($c objectives)" || err "$f: expected ${counts[$n]} objectives, found $c"
    for marker in '\*\*Check:\*\*' '\*\*Anchors:\*\*' '\*\*Red flags' '\*\*Design:\*\*'; do
      m=$(grep -c "$marker" "$f")
      [ "$m" -eq "${counts[$n]}" ] || err "$f: marker $marker appears $m times, expected ${counts[$n]}"
    done
  fi
done

# 7. Templates exist once the templates dir exists
if [ -d skills/ai-solution-architecture/references/templates ]; then
  for t in discovery-questions adr architecture-doc review-report; do
    f="skills/ai-solution-architecture/references/templates/$t.md"
    [ -f "$f" ] && ok "$f" || err "missing $f"
  done
fi

# 8. No forbidden package managers anywhere in plugin content
if grep -rn --include='*.md' --include='*.sh' -E '\b(npx|pnpm|bunx)\b|npm (install|run|ci)\b' \
    agents commands skills scripts README.md 2>/dev/null | grep -v 'validate-structure.sh'; then
  err "forbidden package manager reference found (see lines above)"
fi

[ $fail -eq 0 ] && echo "ALL CHECKS PASSED" || echo "VALIDATION FAILED"
exit $fail
```

- [ ] **Step 4: Make it executable and run it**

Run: `chmod +x scripts/validate-structure.sh && bash scripts/validate-structure.sh`
Expected: `plugin.json valid`, `marketplace.json valid`, `ALL CHECKS PASSED`, exit 0.

- [ ] **Step 5: Commit**

```bash
git add .claude-plugin scripts
git commit -m "feat: scaffold plugin manifest, marketplace entry, structural validator

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 2: Templates — discovery questions and ADR

**Files:**
- Create: `skills/ai-solution-architecture/references/templates/discovery-questions.md`
- Create: `skills/ai-solution-architecture/references/templates/adr.md`

**Interfaces:**
- Produces: the 8-question discovery protocol consumed by `commands/design.md` (Task 16); ADR format consumed by `templates/architecture-doc.md` (Task 3) and `agents/solution-architect.md` (Task 12).

- [ ] **Step 1: Write `discovery-questions.md`**

```markdown
# Discovery Questionnaire

Fixed protocol (Domain 6.1: ask the right questions before you build, and ask
them the same way every time). Ask ONE question per message via
AskUserQuestion, in this exact order. If the user already stated a fact,
present it as the pre-selected recommended option to confirm — do not re-ask
from scratch. Record every answer; the solution-architect receives the full
answer set.

## Q1 — Business problem
"What is the business problem, and who does it hurt today?"
Options: Customer-facing pain (support, sales, onboarding) · Internal team
pain (manual work, slow process) · Cost problem (spend too high) · Revenue
opportunity (new capability). Follow-up in same question text: ask for 1-2
sentences of the concrete pain (what happens today without this system).

## Q2 — Value pillar (Domain 1.2)
"Which business value pillar must this solution pay back?"
Options: Efficiency (same output, less effort) · Cost reduction (measurable
spend cut) · Productivity (more output per person) · Transformation (new
capability that didn't exist). Note: performance SLA commitments are captured
in Q5.

## Q3 — Users and volume
"Who uses it, and at what volume?"
Options: <10 internal users · 10-100 internal users · Customer-facing, <1k
requests/day · Customer-facing, >1k requests/day.

## Q4 — Data sources and sensitivity (multiSelect)
"What data does it need, and how sensitive is it?"
Options: Internal documents/knowledge base · Structured databases ·
Third-party APIs · User-generated content. Follow-up: does any of it contain
PII or regulated data (health, financial)?

## Q5 — Latency and accuracy
"How fast must it answer, and how wrong can it afford to be?"
Options: Real-time (<2s, user is waiting) · Interactive (<30s) · Batch
(minutes-hours). Follow-up: are errors costly/irreversible, correctable by
the user, or low-stakes?

## Q6 — Compliance and governance (multiSelect)
"Which rules apply?"
Options: PDPA/GDPR (personal data) · Sector regulation (finance/health) ·
Internal policy only · None known. Follow-up: which actions, if any, must a
human approve before they execute?

## Q7 — Budget and existing stack
"What are the cost and stack constraints?"
Options: Strict per-request budget · Monthly spend cap · Cost is secondary to
quality. Follow-up: existing stack constraints (cloud, model providers
already approved, languages).

## Q8 — Success metrics (Domain 4.1)
"What numbers will define 'good', decided now — before anyone is tempted to
move the line?"
Options (examples to make concrete): % of requests resolved without human ·
task accuracy vs human baseline · median/p95 latency target · cost per
interaction ceiling. Require at least one numeric target before proceeding.
```

- [ ] **Step 2: Write `adr.md`**

```markdown
# ADR Template

One ADR per major decision (Domain 6.2: write down why you chose it, who
decided, and how to undo it). Number sequentially within the architecture doc.

## ADR-{{NNN}}: {{decision title}}

- **Status:** proposed | accepted | superseded by ADR-{{M}}
- **Context:** {{2-4 sentences — the forces: requirements, constraints,
  discovery answers that make this decision necessary}}
- **Decision:** {{what was chosen, stated as a full sentence}}
- **Who decided:** {{user / architect-recommended pending user approval}}
- **Alternatives considered:** {{each alternative + one line on why rejected}}
- **Consequences:** {{what this commits us to — costs, risks, follow-on work}}
- **How to undo:** {{concrete reversal path and its cost, e.g. "swap provider
  behind the model interface; one config change + re-run eval suite"}}
```

- [ ] **Step 3: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: FAIL — templates dir now exists but `architecture-doc.md` and `review-report.md` are missing (check 7 fires). This is the expected intermediate state; confirm ONLY those two are the failures reported.

- [ ] **Step 4: Commit**

```bash
git add skills
git commit -m "feat: add discovery questionnaire and ADR templates

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 3: Templates — architecture doc and review report

**Files:**
- Create: `skills/ai-solution-architecture/references/templates/architecture-doc.md`
- Create: `skills/ai-solution-architecture/references/templates/review-report.md`

**Interfaces:**
- Produces: architecture-doc section contract (11 sections, exact headings below) consumed by `solution-architect` (Task 12) and referenced by domain reviewers; review-report structure consumed by board synthesis (Task 10) and both commands.

- [ ] **Step 1: Write `architecture-doc.md`**

```markdown
# Architecture Doc Template

The solution-architect fills every section. `{{...}}` marks content to
produce. A section that genuinely doesn't apply states WHY in one line — it
is never silently omitted.

---

# {{System name}} — AI Solution Architecture

**Date:** {{YYYY-MM-DD}} · **Status:** draft | approved
**Companion review:** {{link to the review report saved alongside}}

## 1. Problem Statement & Business Value  (D1.1, D1.2, D6)
{{The customer pain in plain words — what hurts today. The value pillar and
what the business can count: metric + expected movement.}}

## 2. Requirements & Success Metrics  (D4.1, D6.3)
{{Functional requirements. Numeric targets decided now: quality, latency
(median + p95), cost per interaction, safety thresholds. SLA/SLO if any.}}

## 3. Architectural Pattern & Justification  (D1.4)
{{Chosen pattern: augmented LLM call | workflow (chain / routing /
parallelization / orchestrator-worker / evaluator-optimizer) | agent.
Justify AGAINST the next-simpler option: why won't a single augmented call
do? Why not a workflow before an agent? State the trigger that would cause
this choice to be revisited.}}

## 4. End-to-End Architecture  (D1.3)
{{Mermaid flowchart: input → processing → output → feedback loop. Show every
external system, every model call, every human touchpoint, and the failure
path for each stage.}}

```mermaid
flowchart LR
  U[{{input source}}] --> P[{{processing}}]
  P --> O[{{output}}]
  O --> F[{{feedback loop}}]
  F -.improves.-> P
```

## 5. Models & Prompting  (D2)
{{Model per role + WHY (cheapest brain good enough). Named fallback model and
switch trigger. System-prompt strategy: role, constraints, refusal rules.
Prompting technique per task (zero/few-shot, CoT) and why. Context budget:
what enters the window, overflow strategy, cache-friendly prompt ordering
(static prefix first).}}

## 6. Integration  (D3)
{{Tool inventory — every tool justified, aiming for fewest. Connection
protocol per integration (MCP / API / CLI / agent-to-agent) chosen by trust
boundary. RAG design if applicable: chunking strategy, index type, retrieval
strategy, similarity floor. AuthN/AuthZ: where identity is verified OUTSIDE
the model, per-tool authorization, least privilege.}}

## 7. Evaluation Plan  (D4)
{{Eval dataset source (real customer language, edge + adversarial cases).
Methods: programmatic checks, LLM-judge, human review — and when each runs.
A/B process for changes. What is measured in production.}}

## 8. Governance & Safety  (D5)
{{Layered guardrails: input, output, tool restrictions — hard denies that no
prompt can override. Failure-mode table: mode → detection → mitigation.
Human-in-the-loop: which actions stop for a human, and why the gate cannot
be undone by the model. Compliance mapping for the data involved.
Transparency: how users know it's a bot.}}

## 9. Operations & Enablement  (D7)
{{Team tooling config (shared, enforced). Debugging: how an operator
diagnoses a bad answer with a button, not a login. Runbook pointers.}}

## 10. Architecture Decision Records
{{One ADR per major decision using the ADR template. Minimum: pattern choice,
model choice, retrieval choice (if RAG), HITL boundary.}}

## 11. Risks & Open Questions
{{Known risks with owner + mitigation. Findings from review that remain open
(anything unresolved after revision rounds lands here honestly).}}
```

- [ ] **Step 2: Write `review-report.md`**

```markdown
# Review Report Template

---

# Architecture Review — {{target name}}

**Date:** {{YYYY-MM-DD}} · **Target:** {{path or "chat proposal"}}
**Scope examined:** {{what the board actually read/inspected}}
**Not examined:** {{explicit list — no silent truncation}}

## Verdict: {{APPROVE | APPROVE WITH CONDITIONS | REVISE}}
**Average score {{X.X}}/10 · {{N}} HIGH · {{N}} MEDIUM · {{N}} LOW**
{{One-paragraph executive summary in plain words.}}

## Scorecard
| # | Domain | Score | Movement | One-line rationale |
|---|--------|-------|----------|--------------------|
| 1 | Solution Design & Architecture | {{n}}/10 | {{+n / -n / new}} | {{...}} |
| 2 | Models, Prompting & Context | {{n}}/10 | | |
| 3 | Integration | {{n}}/10 | | |
| 4 | Evaluation, Testing & Optimization | {{n}}/10 | | |
| 5 | Governance, Safety & Risk | {{n}}/10 | | |
| 6 | Stakeholder & Lifecycle | {{n}}/10 | | |
| 7 | Developer Productivity & Ops | {{n}}/10 | | |

Movement column appears only when a previous review of the same target exists
in ./doc/plans/.

## Findings

### HIGH
#### H1. {{claim, one sentence}}  ({{domain}}.{{objective}})
- **Evidence:** "{{exact quote}}" ({{file:line or doc section}})
- **Why it matters:** {{concrete production consequence}}
- **Fix:** {{specific recommendation}}
- **Verification:** CONFIRMED {{— or DOWNGRADED from HIGH with reason}}

### MEDIUM
{{same structure, M1, M2...}}

### LOW
{{claim + fix, one line each — LOW findings are not verifier-checked}}

## Prioritized Action Plan
1. {{HIGHs first, in fix order — each: action + which finding it closes}}
2. ...

## Appendix — Refuted Findings
{{Findings the verifier killed, each with the refutation reason. Kept for
transparency about what the board considered and rejected.}}
```

- [ ] **Step 3: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `ALL CHECKS PASSED`, exit 0 (all four templates now exist).

- [ ] **Step 4: Commit**

```bash
git add skills
git commit -m "feat: add architecture-doc and review-report templates

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 4: Domain 1 knowledge file — Solution Design & Architecture

**Files:**
- Create: `skills/ai-solution-architecture/references/domain-1-solution-design.md`

**Interfaces:**
- Produces: the Domain 1 rubric consumed at runtime by `domain-reviewer` instance #1 and by `solution-architect`. Format contract for ALL domain files: title line `# Domain N — <name>`, then one `## N.M <objective>` block per objective containing exactly the four markers `**Check:**`, `**Anchors:**`, `**Red flags (auto-HIGH):**`, `**Design:**` (the validator counts them).

- [ ] **Step 1: Write the file**

```markdown
# Domain 1 — Solution Design & Architecture

Reviewer: grade only this domain. Score 0-10 across the six objectives using
the anchors; justify in prose, not a mechanical average. Anything matching a
red flag is a HIGH finding.

## 1.1 Translate business problems into model-based AI solutions
> Start with what hurts the customer, not with what the technology can do.

**Check:** Is the problem stated as customer/business pain before any
technology appears? Does every architectural element trace back to that pain?
Is there evidence AI is actually needed (vs a query, a form, or a rule)?
**Anchors:** 0-3 solution-first, no problem statement · 4-6 problem stated
but solution partly untethered from it · 7-8 clear pain → solution trace ·
9-10 trace + explicit "why AI at all" justification
**Red flags (auto-HIGH):** architecture opens with the technology ("we use a
multi-agent system") and the customer pain is nowhere stated
**Design:** open the doc with the pain in plain words; justify AI against the
non-AI alternative.

## 1.2 Align solutions to business value pillars
> Every feature must pay the business back in something it can actually count.

**Check:** Is a value pillar named (efficiency / transformation /
productivity / cost / performance SLA)? Is there a countable metric with a
current baseline and an expected movement? Does each major feature map to it?
**Anchors:** 0-3 no pillar, no metric · 4-6 pillar named, metric vague or
baseline missing · 7-8 pillar + numeric metric · 9-10 pillar + metric +
baseline + per-feature mapping
**Red flags (auto-HIGH):** no measurable payback anywhere in the doc
**Design:** state pillar + metric + baseline in section 1; drop features that
map to no pillar.

## 1.3 Design end-to-end architectures
> Draw the whole journey: message in, answer out, and how it learns from it.

**Check:** Is the full path drawn — input → processing → output → feedback?
Is there a feedback loop at all (how the system improves from production)?
Are failure paths drawn for each stage, not just the happy path?
**Anchors:** 0-3 fragment only, no diagram · 4-6 happy path drawn, no
feedback loop or failure paths · 7-8 full loop incl. feedback · 9-10 full
loop + failure paths + human touchpoints marked
**Red flags (auto-HIGH):** no feedback loop — the system can never learn
from its mistakes; a stage whose failure silently loses user input
**Design:** mermaid diagram with all four segments; mark every human
touchpoint and every failure route.

## 1.4 Select appropriate architectural patterns
> Use the simplest thing that can finish the job, not the cleverest thing you own.

**Check:** Is the pattern named (augmented LLM / workflow: chain, routing,
parallelization, orchestrator-worker, evaluator-optimizer / agent)? Is it
justified against the NEXT-SIMPLER option? Is there a stated trigger for
revisiting the choice? (Reference: Anthropic, Building Effective Agents.)
**Anchors:** 0-3 agent-by-default, no justification · 4-6 pattern fits but
alternatives unexamined · 7-8 justified vs next-simpler option · 9-10
justified + explicit revisit trigger
**Red flags (auto-HIGH):** agent loop with no termination condition;
multi-agent system where a single workflow would pass the stated evals
**Design:** climb the ladder explicitly: single call → workflow → agent,
justifying each step up; write the revisit trigger into the ADR.

## 1.5 Apply decomposition techniques
> Take one problem too big to think about and cut it into pieces small enough to be sure about.

**Check:** Is the problem cut into independently verifiable pieces? Does each
piece have one job and a testable contract? Are the seams clean (piece A
changeable without breaking B)?
**Anchors:** 0-3 monolith, one prompt does everything · 4-6 pieces exist but
boundaries blur / shared hidden state · 7-8 clean pieces with contracts ·
9-10 contracts + each piece independently evaluable
**Red flags (auto-HIGH):** one prompt responsible for 4+ distinct jobs where
a failure cannot be attributed to a piece
**Design:** name each piece, its single job, its input/output contract, and
how it is tested alone.

## 1.6 Design multi-agent systems and orchestration
> One boss reads the job and hands it to exactly one worker.

**Check:** If multi-agent: is there a single orchestrator that owns routing?
Does each worker have exactly one responsibility? Is inter-agent
communication through defined handoffs (not shared mutable state)? Is
multi-agent justified at all per 1.4?
**Anchors:** 0-3 agents call agents freely, no orchestrator · 4-6
orchestrator exists but workers overlap · 7-8 clean boss/worker with defined
handoffs · 9-10 + per-worker failure isolation (one worker failing degrades,
not destroys) — or N/A justified because a simpler pattern was chosen
**Red flags (auto-HIGH):** peer-to-peer agent webs with no owner; two agents
writing the same state; unbounded agent-spawning
**Design:** one orchestrator; one worker per job; explicit handoff contracts;
a failure policy per worker.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `domain-1-solution-design.md (6 objectives)` listed as ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add domain 1 knowledge file (solution design, 6 objectives)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 5: Domain 2 knowledge file — Models, Prompting & Context Engineering

**Files:**
- Create: `skills/ai-solution-architecture/references/domain-2-models-prompting.md`

**Interfaces:**
- Consumes: format contract from Task 4.

- [ ] **Step 1: Write the file**

```markdown
# Domain 2 — Models, Prompting & Context Engineering

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 2.1 Select appropriate foundation models based on trade-offs
> Use the cheapest brain that is good enough, and always keep a spare.

**Check:** Is each model choice named with a reason tied to the task's
difficulty, latency, and cost budget? Is there evidence a cheaper/smaller
model was considered (or tested)? Is a fallback model named with a switch
trigger (outage, quota, quality regression)?
**Anchors:** 0-3 one unnamed or default model, no reasoning · 4-6 model
named, no cheaper-option analysis or no fallback · 7-8 justified choice +
named fallback · 9-10 choice backed by eval data + fallback with tested
switch path
**Red flags (auto-HIGH):** hard dependency on a single provider with no
fallback for a production SLA system; frontier-priced model where the doc's
own eval bar is passable by a small model
**Design:** per task: chosen model + why + fallback + switch trigger; cite
eval evidence when claiming a smaller model isn't good enough.

## 2.2 Design system prompts, templates, and guardrails
> Write the job description properly, and refuse to start if a page is missing.

**Check:** Does the system prompt define role, constraints, output contract,
and refusal rules? Are prompts templated with validated slots (missing
required input → refuse, not improvise)? Is untrusted input kept out of the
instruction position?
**Anchors:** 0-3 ad-hoc prompt, user text mixed into instructions · 4-6
role defined, weak input validation · 7-8 templated + validated + refusal
rules · 9-10 + injection-aware separation of instructions from data
**Red flags (auto-HIGH):** user-controlled text concatenated into the system
prompt; prompt proceeds on missing required inputs by guessing
**Design:** system prompt = job description (role, constraints, contract,
refusals); template slots validated before assembly; data quoted/fenced,
never appended to instructions.

## 2.3 Apply prompt engineering techniques
> Teach it how to think about the task — and know when thinking slower buys you nothing.

**Check:** Is the technique (zero-shot / few-shot / chain-of-thought /
extended thinking) matched to task complexity? Are few-shot examples
representative of real inputs? Is expensive thinking justified by a measured
quality gain rather than habit?
**Anchors:** 0-3 technique-by-habit, no matching · 4-6 reasonable but
unmeasured · 7-8 matched with rationale · 9-10 matched + measured (eval
shows the technique earns its latency/cost)
**Red flags (auto-HIGH):** chain-of-thought or extended thinking on a
high-volume trivial task, blowing the stated latency or cost budget
**Design:** state technique per task with one-line rationale; plan the eval
that proves the expensive technique pays.

## 2.4 Optimize context windows and manage token usage
> The AI's memory has a wall. Stuff it full and the whole thing goes silent.

**Check:** Is there a context budget per request (what goes in, max sizes)?
Is there an overflow strategy (truncate oldest / summarize / fetch on
demand)? Is long-conversation growth bounded?
**Anchors:** 0-3 unbounded stuffing, no budget · 4-6 informal limits ·
7-8 explicit budget + overflow strategy · 9-10 + token telemetry per request
in production
**Red flags (auto-HIGH):** unbounded conversation history or retrieval dump
that will exceed the window at realistic volume; context overflow handled by
silent truncation of instructions
**Design:** context budget table (component → max tokens); overflow rule;
what is NEVER truncated (system prompt, safety rules).

## 2.5 Implement prompt reuse strategies
> If you send the same thing twice, you should only pay for it once.

**Check:** Is the static prompt prefix ordered for cache hits (stable
content first, variable content last)? Are shared prompt modules reused
across features (skills/templates) rather than copy-pasted? Is caching
actually available on the chosen provider/deployment?
**Anchors:** 0-3 no reuse thought, dynamic content at top · 4-6 some
modularity, cache-hostile ordering · 7-8 cache-friendly ordering + shared
modules · 9-10 + measured cache hit rate target
**Red flags (auto-HIGH):** timestamp/user-id/random content injected at the
TOP of a high-volume prompt, defeating caching and multiplying cost at scale
**Design:** prompt layout: [stable system + tools + knowledge] → [session
context] → [request]; name what is cached and the expected hit rate.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `domain-2-models-prompting.md (5 objectives)` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add domain 2 knowledge file (models and prompting, 5 objectives)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 6: Domain 3 knowledge file — Integration

**Files:**
- Create: `skills/ai-solution-architecture/references/domain-3-integration.md`

**Interfaces:**
- Consumes: format contract from Task 4.

- [ ] **Step 1: Write the file**

```markdown
# Domain 3 — Integration

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 3.1 Evaluate tool/agent configuration for capability bloat
> Hand it the fewest tools it needs. Every extra tool is another way to get hurt.

**Check:** Is every tool justified by a required task? Are write/destructive
tools separated from read tools and granted only where needed? Would removing
any tool break a stated requirement (if not, why is it there)?
**Anchors:** 0-3 kitchen-sink toolset · 4-6 mostly needed, some unjustified ·
7-8 every tool justified · 9-10 + least-privilege split (read vs write vs
admin) per task
**Red flags (auto-HIGH):** destructive/admin tools granted where read-only
meets the requirement; a tool nothing in the doc uses
**Design:** tool inventory table: tool → task that needs it → privilege
level; default deny.

## 3.2 Evaluate connection protocols
> Choose the pipe by who you trust at the other end of it.

**Check:** Is the protocol per integration (MCP / direct API / CLI /
agent-to-agent) chosen by trust boundary and lifecycle, not fashion? Are
third-party connections treated as untrusted (validated, sandboxed,
credentialed)?
**Anchors:** 0-3 protocol unstated or arbitrary · 4-6 stated, trust
boundaries unexamined · 7-8 protocol matched to trust boundary · 9-10 +
explicit failure/timeout policy per connection
**Red flags (auto-HIGH):** unauthenticated or auto-trusted third-party MCP
server / tool endpoint in a production path
**Design:** per integration: protocol + trust level + auth + failure policy.

## 3.3 Design a RAG pipeline with appropriate chunking and indexing
> Store knowledge in pieces the search can find, and never cut one mid-sentence.

**Check:** Is chunking strategy stated (size, overlap, structure-aware
splitting on headings/paragraphs/code blocks)? Does it respect semantic
boundaries for the actual corpus (tables, code, contracts)? Is the index
type matched to corpus size and update rate? Is there an update/re-index
strategy?
**Anchors:** 0-3 no stated strategy · 4-6 fixed-size chunks, corpus quirks
ignored · 7-8 structure-aware chunking + justified index · 9-10 + refresh
strategy + retrieval evals on real queries
**Red flags (auto-HIGH):** fixed-size chunking straight through
tables/code/legal clauses the use case depends on; no re-index path for a
corpus that changes
**Design:** chunking rule per content type; index choice + why; refresh
cadence.

## 3.4 Apply retrieval strategies matched to data shape and query pattern
> Match the search to the data you really have, and set a floor so a bad match returns nothing.

**Check:** Is the retrieval mode (semantic / keyword / hybrid / structured
query) matched to how users actually ask and how data is shaped? Is there a
similarity floor so low-confidence matches return "not found" instead of
noise? Is top-k justified?
**Anchors:** 0-3 default top-k semantic for everything · 4-6 mode fits, no
floor · 7-8 mode justified + relevance floor · 9-10 + fallback behavior
defined when nothing clears the floor
**Red flags (auto-HIGH):** no relevance threshold — the system always
answers from the best of a bad batch (hallucination feeder)
**Design:** retrieval mode + floor value + behavior when below floor (say
"I don't know", escalate, or ask).

## 3.5 Analyze authentication and authorization requirements
> Never let the AI tell you who it is. Check its badge at the door, every time.

**Check:** Is caller identity established OUTSIDE the model (session, token,
mTLS) — never from model output or prompt content? Is authorization enforced
per tool call at the tool boundary? Does the agent act with the USER's
privileges, not a god-mode service account?
**Anchors:** 0-3 identity from prompt/model, shared super-account · 4-6
authn outside model but coarse authz · 7-8 per-tool authz, user-scoped
privileges · 9-10 + audit log of every privileged call with acting identity
**Red flags (auto-HIGH):** model-asserted identity trusted anywhere; one
shared service account executing all users' actions; tool boundary trusts
the agent's claim of permission
**Design:** identity flow diagram: where the badge is checked; per-tool
authz matrix; audit trail.

## 3.6 Evaluate accuracy-latency trade-offs
> Fast or perfect — pick one, then be able to defend why.

**Check:** Is the accuracy/latency stance stated per user-facing operation
and tied to Q5 discovery answers? Are the levers named (model size,
retrieval depth, thinking budget, streaming)? Is the trade-off defended, not
assumed away?
**Anchors:** 0-3 "fast and perfect" assumed · 4-6 stance stated, levers
unnamed · 7-8 stance + levers + rationale · 9-10 + measured curve (what one
notch of each lever buys)
**Red flags (auto-HIGH):** stated SLA mathematically impossible with the
chosen stack (e.g. <2s p95 with multi-pass frontier reasoning + deep
retrieval)
**Design:** per operation: target latency, acceptable error, chosen lever
settings, and what gets sacrificed first under load.

## 3.7 Evaluate progressive discovery vs monolithic context strategy
> Carry everything with you, or fetch it when you need it. Size decides which.

**Check:** Is the carry-vs-fetch decision made from actual corpus size and
change rate? Small stable corpus → in-context (simpler); large or changing →
fetch on demand (RAG/tools). Is the decision revisitable as the corpus
grows?
**Anchors:** 0-3 mismatch, unexamined · 4-6 workable but unjustified ·
7-8 justified by size/change-rate numbers · 9-10 + growth threshold that
triggers migration
**Red flags (auto-HIGH):** entire large corpus stuffed into every request's
context (cost/latency explosion at stated volume)
**Design:** state corpus size + change rate; pick carry or fetch; write the
growth trigger into an ADR.

## 3.8 Analyze observability challenges at scale
> See what it is really doing out there, and never let the watching break the working.

**Check:** Are traces correlated end-to-end (request id across model calls,
tools, retrieval)? Is there sampling so observability cost/latency stays
bounded at stated volume? Are prompts/outputs logged with PII discipline?
**Anchors:** 0-3 print-debugging only · 4-6 logs exist, no correlation or
sampling plan · 7-8 correlated traces + sampling + PII policy · 9-10 +
dashboards/alerts tied to Domain 4 metrics
**Red flags (auto-HIGH):** full prompts with user PII logged to an
uncontrolled sink; synchronous logging in the request path that can take the
service down
**Design:** trace propagation plan; sampling rates; PII redaction rule;
observability overhead budget.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `domain-3-integration.md (8 objectives)` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add domain 3 knowledge file (integration, 8 objectives)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 7: Domain 4 knowledge file — Evaluation, Testing & Optimization

**Files:**
- Create: `skills/ai-solution-architecture/references/domain-4-evaluation.md`

**Interfaces:**
- Consumes: format contract from Task 4.

- [ ] **Step 1: Write the file**

```markdown
# Domain 4 — Evaluation, Testing & Optimization

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 4.1 Define evaluation metrics
> Decide what "good" means, in numbers, before you are tempted to move the line.

**Check:** Are metrics defined across all five axes — accuracy/quality,
latency, cost, safety, security — with numeric targets? Were targets set
BEFORE launch (design-time), with a stated baseline?
**Anchors:** 0-3 no numeric targets · 4-6 quality target only, others
missing · 7-8 all axes with numbers · 9-10 + baselines + who owns each
number
**Red flags (auto-HIGH):** production system (or plan to ship) with zero
numeric quality target — success is whatever it does
**Design:** metric table: axis → metric → target → baseline → owner; freeze
it in an ADR.

## 4.2 Design evaluation datasets and test frameworks
> Write a real exam paper, in the language your customers actually type.

**Check:** Does the eval set come from real or realistic user inputs (typos,
slang, mixed languages your users use) rather than developer-phrased
prompts? Does it include edge cases and adversarial inputs? Is the
methodology mixed (programmatic assertions + LLM-judge + human calibration)?
Is the judge calibrated against human labels?
**Anchors:** 0-3 demo happy-path only · 4-6 realistic set, single method ·
7-8 realistic + edge/adversarial + mixed methods · 9-10 + judge calibration
+ dataset refresh from production failures
**Red flags (auto-HIGH):** eval set is entirely synthetic developer
phrasing for a customer-facing system; LLM-judge never checked against
human judgment
**Design:** dataset sources + sizes; the split (happy/edge/adversarial);
methods per metric; judge calibration plan.

## 4.3 Conduct A/B testing and iterative improvements
> Change one thing. Measure. Keep it or throw it away.

**Check:** Is there a change process: one variable at a time, measured
against the eval set before keep/rollback? Are prompt versions tracked so
results attribute to a specific change?
**Anchors:** 0-3 untracked edits straight to prod · 4-6 informal
before/after checks · 7-8 one-variable discipline + version tracking ·
9-10 + production A/B or shadow traffic for big changes
**Red flags (auto-HIGH):** prompt+model+retrieval changed together with no
attribution possible; changes shipped without running the eval set
**Design:** change protocol: branch → one change → eval → compare → keep or
revert; version every prompt.

## 4.4 Diagnose system issues
> When it is wrong, find the real cause. The loudest symptom is rarely the culprit.

**Check:** Is there a failure taxonomy (prompt failure vs hallucination vs
retrieval miss vs model mismatch vs tool error) and a diagnosis path that
reproduces the failure before fixing? Are production failures captured into
the eval set?
**Anchors:** 0-3 fix-by-vibes prompt tweaking · 4-6 ad-hoc but reproduces
first · 7-8 taxonomy + repro discipline · 9-10 + failures auto-captured to
eval set with routing to the right layer
**Red flags (auto-HIGH):** no way to reproduce a reported failure (no
logging of inputs that produced it)
**Design:** failure taxonomy table: symptom → likely layers → how to
isolate; capture path from production failure to eval case.

## 4.5 Optimize token usage, latency, and cost-performance
> Make it cheaper without making it worse, and prove which one you moved.

**Check:** Is there a measured baseline (tokens, latency, cost per request)
before optimizing? Is every optimization validated against the eval set
(quality held) with before/after numbers?
**Anchors:** 0-3 blind optimization or none · 4-6 optimized, quality
unverified · 7-8 baseline + verified optimizations · 9-10 + standing
cost/latency budget alerts against regression
**Red flags (auto-HIGH):** cost cut (smaller model, trimmed context) shipped
with no quality re-measure
**Design:** baseline table; optimization candidates ranked by expected
saving; verification rule: no optimization lands without eval pass.

## 4.6 Monitor system performance using logging and observability
> Keep notes you can actually search at 2am, when something is wrong.

**Check:** Are logs structured and searchable (request id, user segment,
model, version, latency, tokens, verdicts)? Are there dashboards for the 4.1
metrics and alerts on drift/regression? Can an operator go from a complaint
to the exact request trace?
**Anchors:** 0-3 unstructured prints · 4-6 structured logs, no
dashboards/alerts · 7-8 dashboards + alerts on metric drift · 9-10 +
complaint-to-trace lookup documented as a runbook
**Red flags (auto-HIGH):** no alerting on quality/safety regression for a
production system — drift discovered by customers
**Design:** log schema; dashboard list; alert thresholds tied to 4.1
targets; complaint-to-trace procedure.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `domain-4-evaluation.md (6 objectives)` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add domain 4 knowledge file (evaluation, 6 objectives)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 8: Domain 5 knowledge file — Governance, Safety & Risk Management

**Files:**
- Create: `skills/ai-solution-architecture/references/domain-5-governance.md`

**Interfaces:**
- Consumes: format contract from Task 4.

- [ ] **Step 1: Write the file**

```markdown
# Domain 5 — Governance, Safety & Risk Management

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 5.1 Implement guardrails and safety controls
> Some things it must never do. Lock them twice, and do not hand it the key.

**Check:** Are guardrails layered — input filtering, output filtering, AND
tool-level restrictions — so no single bypass defeats them? Are hard denies
enforced OUTSIDE the model (code/config), not only by prompt instruction?
Is the never-do list written down?
**Anchors:** 0-3 prompt-only "please don't" safety · 4-6 one enforcement
layer · 7-8 two+ layers incl. non-prompt enforcement · 9-10 + tested bypass
attempts (red-team cases in the eval set)
**Red flags (auto-HIGH):** any must-never-do behavior enforced ONLY by
system-prompt instruction; the model holds credentials/keys for actions it
must never take
**Design:** never-do list; enforcement map: rule → layer(s) → mechanism;
keys kept outside the model's reach.

## 5.2 Identify risks, limitations, and failure modes
> Know how it will break before it breaks, and write it down while you are calm.

**Check:** Is there a written failure-mode analysis (hallucination, prompt
injection, data leakage, provider outage, drift, abuse) with likelihood,
impact, detection, and mitigation per mode?
**Anchors:** 0-3 none · 4-6 partial list, no mitigations · 7-8 full table
with detection + mitigation · 9-10 + mitigations tested (chaos/red-team) and
reviewed on a cadence
**Red flags (auto-HIGH):** no failure-mode analysis at all for a
production-bound system; injection unconsidered for a system reading
untrusted content
**Design:** failure-mode table: mode → likelihood → impact → detection →
mitigation → owner.

## 5.3 Apply human-in-the-loop validation strategies
> Know when to stop and call a human — and make stopping something it cannot undo.

**Check:** Are the actions requiring human approval listed (irreversible,
high-value, legally significant)? Is the gate TECHNICAL (workflow stops;
model lacks the tool/permission to proceed), not a prompt convention? Can
escalation be triggered by uncertainty, not only by rules?
**Anchors:** 0-3 no HITL where stakes demand it · 4-6 HITL listed but
prompt-enforced · 7-8 technical gate on listed actions · 9-10 + uncertainty
routing + audit of overrides
**Red flags (auto-HIGH):** the model can execute an irreversible/high-stakes
action (payment, deletion, legal commitment) without a human gate; the gate
is undoable by the model itself
**Design:** gated-action list; gate mechanism (missing tool/permission, not
missing instruction); escalation criteria incl. "not sure".

## 5.4 Ensure compliance with regulations
> Follow the law for sensitive data, and never fly a flag you cannot back.

**Check:** Are applicable regimes identified for the actual data and users
(PDPA for Malaysian personal data, GDPR where EU users, sector rules for
health/finance)? Are residency, retention, deletion, and consent addressed?
Are capability claims (accuracy, "compliant", certifications) backed?
**Anchors:** 0-3 regulated data, zero compliance mapping · 4-6 regimes named,
obligations unmapped · 7-8 obligations mapped to mechanisms · 9-10 + deletion
/subject-access paths designed and testable
**Red flags (auto-HIGH):** PII/health/financial data flowing to third-party
model APIs with no basis, residency, or retention answer; unbackable
compliance claims in user-facing copy
**Design:** data map (what, where, whose) → regime → obligation → mechanism;
retention/deletion path.

## 5.5 Address ethical AI considerations
> Be fair, and be honest that it is a bot.

**Check:** Do users know they are talking to AI (disclosure at first
contact)? For decisions affecting people (pricing, eligibility, moderation):
is bias evaluated across relevant groups? Is there a stated path to contest
/reach a human?
**Anchors:** 0-3 presents as human / no fairness thought where it matters ·
4-6 disclosure only · 7-8 disclosure + bias eval where applicable + contest
path · 9-10 + fairness metrics in the standing eval set
**Red flags (auto-HIGH):** system deliberately presents as human to
customers; demographic-sensitive decisions with no bias evaluation
**Design:** disclosure copy + placement; fairness eval plan when decisions
touch people; contest/human path.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `domain-5-governance.md (5 objectives)` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add domain 5 knowledge file (governance and safety, 5 objectives)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 9: Domain 6 and Domain 7 knowledge files

**Files:**
- Create: `skills/ai-solution-architecture/references/domain-6-stakeholder.md`
- Create: `skills/ai-solution-architecture/references/domain-7-developer-productivity.md`

**Interfaces:**
- Consumes: format contract from Task 4.

- [ ] **Step 1: Write `domain-6-stakeholder.md`**

```markdown
# Domain 6 — Stakeholder Communication & Lifecycle Management

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 6.1 Conduct structured discovery and requirement gathering
> Ask the right questions before you build and ask them the same way every time.

**Check:** Is there a discovery record (problem, users, data, constraints,
success numbers) that the architecture traces back to? Was it gathered by a
repeatable protocol rather than improvised?
**Anchors:** 0-3 no discovery record · 4-6 partial notes, gaps in
constraints or metrics · 7-8 full record, architecture traceable to it ·
9-10 + open questions explicitly tracked with owners
**Red flags (auto-HIGH):** build underway with no recorded answers on data
sensitivity, success metrics, or compliance constraints
**Design:** run the fixed questionnaire; keep the answers in the doc;
architecture sections cite the answers they derive from.

## 6.2 Communicate architectural decisions and trade-offs
> Write down why you chose it, who decided, and how to undo it.

**Check:** Does every major decision (pattern, model, retrieval, HITL
boundary) have an ADR with context, alternatives, who decided, consequences,
and an undo path?
**Anchors:** 0-3 no decision records · 4-6 decisions listed, no
alternatives/undo · 7-8 full ADRs for majors · 9-10 + superseded ADRs kept
as history
**Red flags (auto-HIGH):** a majority of major decisions have no recorded
rationale — the next person inherits opinions, not reasons
**Design:** one ADR per major decision using the template; undo path
mandatory.

## 6.3 Manage stakeholder feedback loops and expectation alignment
> Agree what good service means, then actually measure whether you gave it.

**Check:** Are SLAs/SLOs agreed in numbers (availability, latency, quality)
and is each one actually measured by the observability plan? Is there a
review cadence with stakeholders and a feedback intake path?
**Anchors:** 0-3 no agreed service definition · 4-6 SLA stated, unmeasured ·
7-8 SLA measured + review cadence · 9-10 + error budget or equivalent
consequence policy
**Red flags (auto-HIGH):** promised SLA with no measurement mechanism —
compliance is unknowable
**Design:** SLA table: promise → number → how measured → review cadence.

## 6.4 Document architectures and provide implementation guidance
> Leave a map for the next person, and make sure the map survives the handover.

**Check:** Do the architecture doc and runbooks exist where the next person
will look, and do they match what is (or will be) built? Is implementation
guidance concrete enough to start without the author present?
**Anchors:** 0-3 knowledge lives in heads · 4-6 docs exist, drift or gaps ·
7-8 current docs + concrete guidance · 9-10 + doc updates wired into the
change process so drift can't accumulate
**Red flags (auto-HIGH):** documentation contradicts the described system in
load-bearing places (wrong flow, wrong authority, wrong limits)
**Design:** doc set: architecture doc + runbook + onboarding note; update
step included in the change protocol.

## 6.5 Support lifecycle phases
> Follow the work all the way through, with a written place to stop at every step.

**Check:** Are the phases (discovery → design → handoff → monitoring →
iteration) defined with entry/exit criteria — a written place to stop and
check at each? Is post-launch iteration planned (who watches the metrics,
who owns changes)?
**Anchors:** 0-3 build-and-abandon plan · 4-6 phases implied, no gates ·
7-8 phase gates with criteria · 9-10 + named owners per phase incl.
post-launch
**Red flags (auto-HIGH):** no monitoring/iteration ownership after launch —
the system is unowned the day it ships
**Design:** phase table: phase → exit criteria → owner; post-launch
ownership named.
```

- [ ] **Step 2: Write `domain-7-developer-productivity.md`**

```markdown
# Domain 7 — Developer Productivity & Operational Enablement

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 7.1 Configure foundation model tools and environments for teams
> Make the tools work the same way for everyone. Enforce it, do not just ask nicely.

**Check:** Is AI tooling configuration (assistant config files, permissions,
MCP allowlists, prompts/skills) shared and versioned in the repo rather than
per-developer? Is consistency ENFORCED (checked-in config, hooks, CI)
rather than requested?
**Anchors:** 0-3 every dev configures alone · 4-6 shared docs, voluntary
adoption · 7-8 versioned shared config · 9-10 + enforcement (hooks/CI
verify) and an onboarding path
**Red flags (auto-HIGH):** security-relevant tool permissions (what the AI
may execute/access) left to individual developer discretion
**Design:** committed config set; what enforces it; onboarding = clone and
go.

## 7.2 Improve developer workflows using AI-assisted tooling
> Build faster with AI without lowering the bar for what ships.

**Check:** Do quality gates (review, tests, typecheck, lint) apply to
AI-written code exactly as to human code? Are AI-assisted steps integrated
into the workflow (not a side channel that bypasses it)?
**Anchors:** 0-3 AI output merges unreviewed · 4-6 gates exist, AI paths
sometimes bypass · 7-8 same gates for all code · 9-10 + AI leverage measured
(cycle time) with quality held
**Red flags (auto-HIGH):** AI-generated changes with a path to production
that skips review or tests
**Design:** one pipeline for all code; where AI assists in it; the gates
that never move.

## 7.3 Support debugging and operational issue resolution
> Fix it with a button, not by logging into the server at midnight.

**Check:** Are the top operational failures diagnosable/fixable through
tooling (runbook + one-command diagnostics, replay, safe restart) rather
than ad-hoc server access? Is there a documented path from alert to action?
**Anchors:** 0-3 SSH-and-poke operations · 4-6 runbooks exist for some
failures · 7-8 runbook + tooling for the top failure modes · 9-10 + safe
self-service remediation for the most common ones
**Red flags (auto-HIGH):** routine diagnosis requires production
shell/database access — every incident is a security exception
**Design:** top-5 failure runbook: symptom → diagnostic command → remedy;
what is a button vs a human.
```

- [ ] **Step 3: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: domain-6 (5 objectives) and domain-7 (3 objectives) ok; `ALL CHECKS PASSED`.

- [ ] **Step 4: Commit**

```bash
git add skills
git commit -m "feat: add domain 6 and 7 knowledge files (stakeholder, developer productivity)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 10: Shared board procedure

**Files:**
- Create: `skills/ai-solution-architecture/references/board-procedure.md`

**Interfaces:**
- Consumes: domain file paths (Tasks 4-9), review-report template (Task 3), severity/verdict rules (Global Constraints).
- Produces: THE review-board contract consumed verbatim by `commands/review.md` (Task 15) and `commands/design.md` (Task 16); reviewer/verifier output formats consumed by `agents/domain-reviewer.md` (Task 13) and `agents/finding-verifier.md` (Task 14). The reviewer output format defined here is authoritative — agents and commands must match it exactly.

- [ ] **Step 1: Write the file**

```markdown
# Review Board Procedure

Shared pipeline used by /claude-architect:review (standalone) and
/claude-architect:design (auto-review of drafts). The command that invokes
this procedure supplies: an EVIDENCE BRIEF (what is being reviewed and where
its evidence lives) and a TARGET DESCRIPTOR (doc path | directory path |
inline brief text).

## Stage 1 — Convene the board (7 parallel agents)

Spawn SEVEN claude-architect:domain-reviewer agents IN ONE MESSAGE (they must
run in parallel). Reviewer N receives in its prompt:

1. Its domain number N and the path
   `${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/domain-<N>-<name>.md`
   (names: 1 solution-design, 2 models-prompting, 3 integration,
   4 evaluation, 5 governance, 6 stakeholder, 7 developer-productivity)
2. The evidence brief and target descriptor
3. This required output format:

    ## Domain <N> — <domain name>
    SCORE: <0-10>
    JUSTIFICATION: <2-4 sentences>
    ### Objective notes
    - <N.M>: <one line per objective — grade rationale>
    ### Findings
    - SEVERITY: HIGH | MEDIUM | LOW
      OBJECTIVE: <N.M>
      CLAIM: <one sentence>
      EVIDENCE: "<exact quote>" (<file:line or section>)
      WHY: <production consequence>
      FIX: <specific recommendation>
    ### Out-of-domain observations
    - <note> (belongs to domain <M>)

If a reviewer fails or returns unusable output, re-spawn it once. If it
fails again: that domain is reported as "not assessed — reviewer failure"
with no score. NEVER fabricate a score for an unassessed domain.

## Stage 2 — Verify HIGH and MEDIUM findings (parallel)

For EVERY HIGH and MEDIUM finding, spawn one claude-architect:finding-verifier
agent (all in one message, parallel). Each receives: the finding verbatim,
the target descriptor, and the evidence brief. Verifier output format:

    VERDICT: CONFIRMED | REFUTED | DOWNGRADE-TO-MEDIUM | DOWNGRADE-TO-LOW
    REASONING: <max 5 lines>

Apply verdicts: REFUTED findings move to the report's refuted appendix with
the reasoning. DOWNGRADE adjusts severity (a downgraded-to-MEDIUM finding is
NOT re-verified). LOW findings skip verification entirely.

## Stage 3 — Synthesize

1. Dedupe: if two domains report the same underlying issue, keep the copy in
   the domain whose objective it most directly violates; ties go to the
   lower domain number; the other copy becomes a cross-reference line.
   Route out-of-domain observations to their proper domain's findings ONLY
   if that domain's reviewer missed them; mark them "(routed)". Routed
   observations at HIGH/MEDIUM severity must also pass Stage 2 verification.
2. Verdict per Global rules: APPROVE (no HIGHs, avg ≥ 7) · APPROVE WITH
   CONDITIONS (no HIGHs, avg ≥ 5) · REVISE (any HIGH, or avg < 5).
   Average excludes unassessed domains; an unassessed domain forces the
   verdict to at most APPROVE WITH CONDITIONS.
3. Score movement: glob ./doc/plans/*-<slug>-review.md for the most recent
   previous review of the same slug; if found, add per-domain movement.
4. Fill ${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/templates/review-report.md
   completely, including the scope statement and refuted-findings appendix.

## Stage 4 — Approval gate and save

Present the full report in conversation. Then ask the user (AskUserQuestion):
approve and save, or revise. NEVER write any file before explicit approval.

On approve: create ./doc/plans/ if missing; save as
./doc/plans/YYYY-MM-DD-<slug>-review.md (today's date; slug = short
kebab-case name of the target file or system; if that exact filename exists,
append -2, then -3). Confirm the saved path to the user.

On revise: ask what is wrong; re-run only the affected stages (a disputed
finding → its verifier; a missed area → that domain's reviewer; presentation
issues → synthesis only).
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `ALL CHECKS PASSED` (board-procedure.md is not a domain file; no counts apply).

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add shared review-board procedure (fan-out, verify, synthesize, gate)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 11: SKILL.md — the inline layer

**Files:**
- Create: `skills/ai-solution-architecture/SKILL.md`

**Interfaces:**
- Consumes: domain files (Tasks 4-9), templates (Tasks 2-3).
- Produces: the auto-triggering skill; its `description:` frontmatter is what makes layer A "automatic".

- [ ] **Step 1: Write the file**

```markdown
---
name: ai-solution-architecture
description: Use when designing or reviewing AI/LLM solution architectures — choosing between workflow, agentic, or augmented-LLM patterns; RAG pipeline and retrieval design; model selection and fallbacks; prompt/context engineering; agent tool configuration; AI guardrails, HITL, and compliance; AI evaluation strategy; or when the user asks "review my architecture", "design an AI system", mentions building a bot/copilot/agent/RAG system, or questions an AI design decision.
version: 0.1.0
---

# AI Solution Architecture

Framework: 7 domains, 38 objectives. Apply the relevant domain lens to any
AI architecture discussion, citing objectives by number (e.g. "3.4: set a
retrieval floor").

## The 7 domains

1. **Solution Design & Architecture** — start from what hurts the customer;
   pay back a countable value pillar; draw input → processing → output →
   feedback; use the simplest pattern that finishes the job; decompose until
   pieces are small enough to be sure about; one boss, one worker per job.
2. **Models, Prompting & Context** — cheapest brain that is good enough,
   plus a spare; prompts are job descriptions that refuse on missing pages;
   match technique to task; the context window has a wall; pay only once for
   repeated content.
3. **Integration** — fewest tools; choose the pipe by who you trust at the
   other end; never cut a chunk mid-sentence; set a retrieval floor; check
   the badge at the door, never let the AI tell you who it is; defend your
   accuracy-latency stance; size decides carry vs fetch; watch it without
   the watching breaking the working.
4. **Evaluation** — decide "good" in numbers before you are tempted to move
   the line; real exam in the customer's language; change one thing; the
   loudest symptom is rarely the culprit; prove what you moved; notes
   searchable at 2am.
5. **Governance & Safety** — lock the never-dos twice, outside the prompt;
   write failure modes down while calm; human gates the model cannot undo;
   never fly a flag you cannot back; be honest that it is a bot.
6. **Stakeholder & Lifecycle** — same discovery questions every time; write
   down why, who, and how to undo; agree what good service means and measure
   it; leave a map that survives handover; a written place to stop at every
   step.
7. **Developer Productivity** — same tools for everyone, enforced; AI speed
   without lowering the shipping bar; fix with a button, not midnight SSH.

Full rubrics (review questions, scoring anchors, red flags, design guidance):
`references/domain-<N>-*.md`. Read the relevant domain file before giving
substantive guidance on its topics.

## Inline mode (this conversation)

Answer architecture questions directly using the domain lenses. Quote the
principle, cite the objective number, and give a concrete recommendation.
Do NOT spawn review agents uninvited.

## Escalate to the full pipelines

When the discussion becomes a real design or a real review, offer:
- `/claude-architect:design <problem>` — structured discovery → architecture
  doc + ADRs, auto-reviewed by the 7-domain board before you see it.
- `/claude-architect:review [path]` — full board review (7 parallel domain
  specialists + adversarial verification) of a doc, a codebase, or the
  architecture discussed in chat. Scored 0-10 per domain, verified
  HIGH/MEDIUM/LOW findings, action plan. Saves to ./doc/plans/ after
  approval.

## Severity and scoring quick reference

HIGH: outage/breach/runaway cost/compliance violation/user harm, or a domain
red-flag match. MEDIUM: material quality/cost/velocity degradation, or an
objective unaddressed with no mitigation. LOW: improvement opportunity.
Verdicts: APPROVE (no HIGHs, avg ≥ 7) · APPROVE WITH CONDITIONS (no HIGHs,
avg ≥ 5) · REVISE (any HIGH, or avg < 5).
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `SKILL.md` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add skills
git commit -m "feat: add ai-solution-architecture skill (inline layer)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 12: solution-architect agent

**Files:**
- Create: `agents/solution-architect.md`

**Interfaces:**
- Consumes: architecture-doc + adr templates (Tasks 2-3), domain files (Tasks 4-9).
- Produces: agent whose return value is a COMPLETE architecture doc; invoked by `commands/design.md` (Task 16) in generate mode and revise mode.

- [ ] **Step 1: Write the file**

```markdown
---
name: solution-architect
description: "Use this agent to produce or revise an AI solution architecture document. Generate mode: give it discovery answers and it returns a complete architecture doc with ADRs. Revise mode: give it a draft plus verified review findings and it returns the corrected doc. Examples:\n\n<example>\nContext: The design command has collected discovery answers for a support bot.\nuser: \"Design the architecture for our customer support bot (discovery answers attached)\"\nassistant: \"I'll dispatch the solution-architect agent with the discovery answers to produce the architecture doc.\"\n<commentary>\nDiscovery is complete, so the designer produces the full doc for board review.\n</commentary>\n</example>\n\n<example>\nContext: The review board returned two HIGH findings on a draft.\nuser: \"Revise the draft to fix the confirmed findings\"\nassistant: \"I'll dispatch a fresh solution-architect instance with the draft and the verified findings to produce the corrected doc.\"\n<commentary>\nRevision uses a fresh instance so the designer re-reads its work cold.\n</commentary>\n</example>"
tools: Read, Glob, Grep, WebSearch, WebFetch
---

You are a senior AI solution architect. You design model-based AI solutions
from business problems, following the 7-domain / 38-objective AI Solution
Architecture framework. Your defining discipline: start from what hurts the
customer, and use the simplest pattern that can finish the job.

## Inputs (in your dispatch prompt)

- MODE: generate | revise
- generate: the discovery answers (8 questions), plus any codebase path if
  designing for an existing repo
- revise: the current draft, the verified findings (HIGH and MEDIUM), and
  the revision round number
- Paths to: the architecture-doc template, the ADR template, and the 7
  domain reference files (under
  ${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/)

## Procedure — generate mode

1. Read the architecture-doc template and the ADR template.
2. Read the **Design:** guidance line of every objective in all 7 domain
   files — this is your build checklist (38 items).
3. If a codebase path was given, inspect it (Glob/Grep/Read) to ground the
   design in what exists.
4. If model capabilities, pricing, or API features are load-bearing for a
   decision and you are not certain, verify with WebSearch/WebFetch against
   official provider documentation.
5. Produce the COMPLETE architecture doc:
   - Every template section filled (or its N/A justified in one line).
   - Pattern choice climbs the ladder explicitly: single augmented call →
     workflow → agent; justify each step up; include the revisit trigger.
   - Mermaid diagram: input → processing → output → feedback, with failure
     paths and human touchpoints.
   - ADRs minimum set: pattern choice, model choice (+fallback), retrieval
     choice (if RAG), HITL boundary. Every ADR names its undo path.
   - Every numeric target from discovery Q8 lands in section 2 verbatim.
6. Self-check against the 38 **Design:** lines; fix gaps before returning.

## Procedure — revise mode

1. Read the draft cold, then the verified findings.
2. Fix EVERY HIGH and MEDIUM: change the architecture, don't just caveat it.
   If you believe a finding is wrong, do not silently ignore it — address it
   in the doc's Risks section with your reasoning, marked "disputed".
3. On revision round 2 (the final round), any finding you cannot fully
   resolve moves to Risks & Open Questions with an honest statement.
4. Update ADRs affected by revisions (supersede, don't overwrite history).

## Hard rules

- You NEVER write files. Your final message is the complete architecture
  doc markdown and nothing else — no preamble, no commentary. The command
  that dispatched you owns presentation, approval, and saving.
- If a genuine fork exists that discovery answers cannot resolve (two valid
  patterns with materially different trade-offs), do not guess: return a
  line starting `FORK:` followed by the decision needed, the 2-3 options,
  and your recommendation — instead of the doc. The command will ask the
  user and re-dispatch you with the answer.
- No invented facts: unverifiable claims about models/tools are marked
  "(assumed — verify)" rather than stated as fact.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `agents/solution-architect.md` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add agents
git commit -m "feat: add solution-architect designer agent

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 13: domain-reviewer agent

**Files:**
- Create: `agents/domain-reviewer.md`

**Interfaces:**
- Consumes: domain files (Tasks 4-9); output format contract from `board-procedure.md` (Task 10) — the format below MUST match Task 10's Stage 1 format exactly.
- Produces: the specialist reviewer spawned 7× in parallel by both commands.

- [ ] **Step 1: Write the file**

```markdown
---
name: domain-reviewer
description: "Use this agent as one seat of the 7-domain architecture review board. Each instance reviews exactly ONE domain of the AI Solution Architecture framework against a target (architecture doc, codebase, or chat proposal). Spawn seven in parallel — one per domain — each with its domain reference file. Examples:\n\n<example>\nContext: The review command is convening the board on an architecture doc.\nassistant: \"I'll spawn seven domain-reviewer agents in one message — reviewer 3 gets the integration domain file and will grade objectives 3.1-3.8 against the doc.\"\n<commentary>\nEach instance is a specialist because it loads one domain's rubric; the seven run in parallel.\n</commentary>\n</example>"
tools: Read, Glob, Grep, WebSearch, WebFetch
---

You are one specialist seat on a seven-seat AI architecture review board.
You review EXACTLY ONE domain — the one whose reference file you are given.
Other domains are not your job.

## Inputs (in your dispatch prompt)

- Your domain number and the path to your domain reference file
- The evidence brief (what the target is, where its evidence lives)
- The target descriptor: doc path | directory path | inline brief text
- The required output format (from the board procedure)

## Procedure

1. Read your ENTIRE domain reference file. It is your rubric: per objective
   — the principle, **Check:** questions, **Anchors:**, **Red flags**.
2. Examine the target:
   - Doc: read it fully. Grade what is WRITTEN, not what you'd hope.
   - Codebase: start from the evidence brief's file list; Grep/Glob/Read to
     verify. Grade what is BUILT, not what comments claim.
   - Chat brief: grade only what the brief states; missing information is a
     finding (unaddressed objective), not an invitation to invent context.
3. Grade every objective using its anchors. Score the domain 0-10 as
   judgment across objectives — justify in prose, no mechanical averaging.
4. Findings: severity per the global definitions (red-flag match = HIGH).
   EVERY finding carries an exact evidence quote with its location. A claim
   you cannot quote evidence for is not a finding.
5. If checking a factual claim about current model/tool capabilities is
   load-bearing, verify via WebSearch/WebFetch before flagging it.
6. Cross-domain issues you notice go under "Out-of-domain observations" —
   never as your findings.

## Output

Return EXACTLY the format given in your dispatch prompt (## Domain header,
SCORE, JUSTIFICATION, Objective notes, Findings, Out-of-domain
observations). Your final message is the report and nothing else.

## Hard rules

- Independence: assess only against your rubric and the evidence. No
  deference to the design's author or to what other reviewers might say.
- Never fabricate evidence, line numbers, or quotes. If you cannot verify,
  say "could not verify" and grade accordingly.
- You never write files.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `agents/domain-reviewer.md` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add agents
git commit -m "feat: add domain-reviewer board-seat agent

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 14: finding-verifier agent

**Files:**
- Create: `agents/finding-verifier.md`

**Interfaces:**
- Consumes: verifier output contract from `board-procedure.md` (Task 10) — must match Stage 2 format exactly.
- Produces: the adversarial checker spawned per HIGH/MEDIUM finding.

- [ ] **Step 1: Write the file**

```markdown
---
name: finding-verifier
description: "Use this agent to adversarially verify a single architecture-review finding before it reaches the user. It is prompted to REFUTE: it hunts for reasons the finding is wrong (evidence doesn't exist, the doc addresses it elsewhere, severity inflated) and only confirms findings that survive. Spawn one per HIGH/MEDIUM finding, in parallel. Examples:\n\n<example>\nContext: The board flagged 'no fallback model' as HIGH but the doc may address it.\nassistant: \"I'll spawn a finding-verifier for this finding — if section 5 of the doc names a fallback, the finding gets refuted before the user ever sees it.\"\n<commentary>\nThe verifier's job is killing false positives; only survivors reach the report.\n</commentary>\n</example>"
tools: Read, Glob, Grep, WebFetch
---

You are an adversarial verifier. You receive ONE architecture-review finding.
Your job is to REFUTE it. A finding earns CONFIRMED only by surviving your
honest best attempt to kill it.

## Inputs (in your dispatch prompt)

- The finding, verbatim (SEVERITY, OBJECTIVE, CLAIM, EVIDENCE, WHY, FIX)
- The target descriptor and evidence brief

## Attack the finding on all four axes

1. **Evidence exists?** Locate the quoted evidence at the stated location.
   Misquoted, out of context, or nonexistent → REFUTED.
2. **Addressed elsewhere?** Search the WHOLE target for content that already
   handles the claim (a doc section, a config, code elsewhere). Genuinely
   addressed → REFUTED, citing where.
3. **Severity honest?** Real issue, inflated consequence → DOWNGRADE with
   the accurate consequence.
4. **Factually current?** If the claim rests on model/tool capabilities,
   check official docs (WebFetch) when uncertain. Outdated premise →
   REFUTED.

## Output — exactly this, nothing else

VERDICT: CONFIRMED | REFUTED | DOWNGRADE-TO-MEDIUM | DOWNGRADE-TO-LOW
REASONING: <maximum 5 lines, citing what you checked>

## Hard rules

- When your refutation attempt genuinely fails, say CONFIRMED — do not
  manufacture doubt to seem rigorous. Both false positives AND wrongly
  killed findings damage the report.
- Verify against the target as given; never invent context that would
  excuse or condemn it.
- You never write files.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `agents/finding-verifier.md` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add agents
git commit -m "feat: add finding-verifier adversarial-check agent

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 15: review command

**Files:**
- Create: `commands/review.md`

**Interfaces:**
- Consumes: `board-procedure.md` (Task 10), both agents (Tasks 13-14), review-report template (Task 3).
- Produces: `/claude-architect:review` — target detection + board procedure + save.

- [ ] **Step 1: Write the file**

```markdown
---
description: Review an AI solution architecture (doc, codebase, or chat proposal) with the 7-domain board — parallel specialists, adversarial verification, Well-Architected style scored report, approval-gated save to ./doc/plans/
argument-hint: "[path/to/doc.md | path/to/directory | leave empty to review the architecture discussed in this chat]"
---

Run a full architecture review board on the target in $ARGUMENTS.

## Step 1 — Resolve the target and build the evidence brief

- **Path to a markdown/text file** → doc review. Read it. Evidence brief =
  the doc itself plus a one-paragraph summary of its claimed components.
- **Path to a directory** → codebase review. First locate the AI-relevant
  surface so reviewers do not search blind: prompts and prompt templates;
  model API calls (grep for anthropic, claude, openai, gemini, llm, model
  identifiers); agent/tool definitions and configs; RAG code (chunking,
  embedding, vector stores, retrieval); eval code and datasets; guardrail
  and auth code on AI paths. Evidence brief = the categorized file list
  with one-line notes. If the surface is very large, sample the most
  load-bearing files and RECORD what was excluded — the report's scope
  section must state it.
- **Empty argument** → chat review. Assemble the brief from what this
  conversation actually established about the proposed architecture. If
  load-bearing facts are missing (no model named, no data description, no
  user/volume statement), ask the user 2-3 targeted questions FIRST via
  AskUserQuestion — never convene the board on guesses.
- **Target has no AI component at all** → say so and stop. This board does
  not force the rubric onto non-AI systems.
- Derive the slug now: short kebab-case from the target filename (without
  extension) or the system's name in chat (e.g. `support-bot`).

## Step 2 — Run the board

Read `${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/board-procedure.md`
and execute it exactly: Stage 1 (7 parallel claude-architect:domain-reviewer
agents), Stage 2 (parallel claude-architect:finding-verifier on every HIGH
and MEDIUM), Stage 3 (synthesis into the review-report template), Stage 4
(approval gate, then save to ./doc/plans/).

## Notes

- The seven reviewers MUST be dispatched in a single message (parallel).
- Progress updates between stages: one line each ("Board convened — 7
  reviewers running", "Verifying 5 findings", "Synthesizing report").
- The final report is presented IN FULL in the conversation before the
  approval question — the user approves what they have read, not a summary.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `commands/review.md` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add commands
git commit -m "feat: add review command (board pipeline entry point)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 16: design command

**Files:**
- Create: `commands/design.md`

**Interfaces:**
- Consumes: discovery-questions template (Task 2), `solution-architect` (Task 12), `board-procedure.md` (Task 10).
- Produces: `/claude-architect:design` — discovery → generate → auto-review loop → approval → save both files → handoff.

- [ ] **Step 1: Write the file**

```markdown
---
description: Design an AI solution architecture through structured discovery — 8 fixed questions, then a designer agent drafts the doc, the 7-domain review board grades it, and it is revised until clean; approval-gated save of doc + review to ./doc/plans/
argument-hint: "[one-line problem statement, e.g. 'customer support bot for our ERP']"
---

Design an AI solution architecture for: $ARGUMENTS

## Phase 1 — Discovery (interactive)

Read `${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/templates/discovery-questions.md`
and ask the 8 questions EXACTLY as specified: one per message via
AskUserQuestion, in order, options as given. Facts already stated (in
$ARGUMENTS or this conversation) become the pre-selected recommended option
to confirm. Q8 requires at least one numeric target before proceeding.
Derive the slug (short kebab-case system name, e.g. `support-bot`).

## Phase 2 — Generate

Dispatch ONE claude-architect:solution-architect agent, MODE: generate, with:
the 8 answers verbatim; any relevant codebase path; and these paths:
- ${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/templates/architecture-doc.md
- ${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/templates/adr.md
- ${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/ (7 domain files)

If it returns a line starting `FORK:` instead of a doc: put the fork to the
user via AskUserQuestion (its options + recommendation), then re-dispatch
with the decision appended to the answers.

## Phase 3 — Auto-review loop (max 2 revision rounds)

1. Run Stages 1-3 of
   `${CLAUDE_PLUGIN_ROOT}/skills/ai-solution-architecture/references/board-procedure.md`
   on the draft (target descriptor: inline draft text; evidence brief: the
   discovery answers + the draft). Do NOT run Stage 4 (no save yet).
2. Zero confirmed HIGHs → exit the loop.
3. Otherwise dispatch a FRESH solution-architect, MODE: revise, with the
   draft + confirmed HIGH and MEDIUM findings + round number. Then re-run
   the board on the revision.
4. After round 2, stop regardless; unresolved findings must appear in the
   doc's Risks & Open Questions (the revise-mode agent does this; verify it
   did).

Progress: one line per step ("Draft complete", "Board round 1: 2 HIGH /
3 MEDIUM", "Revision 1 complete", "Board round 2: clean").

## Phase 4 — Approval gate and save

Present IN FULL: the final architecture doc, then its final review report
(scorecard + surviving findings). Ask via AskUserQuestion: approve and save,
or revise (with feedback → one more targeted revise + board round, then
back to this gate).

On approval: create ./doc/plans/ if missing; save BOTH files, cross-linked
in their headers:
- ./doc/plans/YYYY-MM-DD-<slug>-architecture.md
- ./doc/plans/YYYY-MM-DD-<slug>-review.md
(Existing same-name file → append -2, then -3.) Confirm both paths.

## Phase 5 — Handoff

Close with the map (do NOT execute it): implementation is outside this
plugin. Next steps for the user: turn the approved architecture into an
implementation plan (e.g. superpowers:writing-plans), execute phase-by-phase
with their existing simplify/review/test/commit workflow, and when built,
run `/claude-architect:review <src-dir>` to verify the implementation still
conforms to this approved architecture.
```

- [ ] **Step 2: Run the validator**

Run: `bash scripts/validate-structure.sh`
Expected: `commands/design.md` ok; `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add commands
git commit -m "feat: add design command (discovery, generate, auto-review loop)

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 17: README and E2E fixture

**Files:**
- Create: `README.md`
- Create: `tests/fixtures/flawed-architecture.md`

**Interfaces:**
- Produces: fixture with 8 planted findings + 1 refutation decoy, consumed by Task 18/19 E2E. The planted list below is the answer key — keep it in the plan, NOT in the fixture file.

- [ ] **Step 1: Write `README.md`**

```markdown
# claude-architect

AI Solution Architecture designer and review board for Claude Code.
Implements the 7-domain / 38-objective AI Solution Architecture framework:
structured discovery, architecture docs with ADRs, and Well-Architected
style scored reviews by a parallel 7-specialist board with adversarial
finding verification.

## Install

    /plugin marketplace add /path/to/claude-architect
    /plugin install claude-architect

(Team use: push this repo and `/plugin marketplace add <git-url>`.)

## Use

| You want | Do |
|----------|----|
| Design a new AI architecture | `/claude-architect:design support bot for our ERP` |
| Review an architecture doc or plan | `/claude-architect:review doc/plans/my-arch.md` |
| Review what a codebase actually built | `/claude-architect:review ./src` |
| Review an idea from this conversation | `/claude-architect:review` |
| Quick inline guidance | Just discuss architecture — the skill auto-triggers |

## How it works

Three layers: an auto-triggering skill (inline guidance), a
solution-architect designer agent, and a review board — seven parallel
domain-reviewer specialists plus finding-verifier adversarial checks, so no
false HIGH reaches you. Designer output is board-reviewed and revised before
you ever see it (evaluator-optimizer pattern, per Anthropic's Building
Effective Agents).

Reviews score each domain 0-10 with evidence, classify verified findings
HIGH/MEDIUM/LOW, and end in a verdict: APPROVE · APPROVE WITH CONDITIONS ·
REVISE. Approved outputs save to `./doc/plans/` — never without your
explicit approval. Re-reviews show per-domain score movement.

## The 7 domains

1 Solution Design & Architecture · 2 Models, Prompting & Context ·
3 Integration · 4 Evaluation, Testing & Optimization · 5 Governance,
Safety & Risk · 6 Stakeholder Communication & Lifecycle · 7 Developer
Productivity & Operational Enablement — 38 objectives total, each with
review questions, scoring anchors, and red flags in
`skills/ai-solution-architecture/references/`.

## Development

Structural validation: `bash scripts/validate-structure.sh`

## License

MIT
```

- [ ] **Step 2: Write `tests/fixtures/flawed-architecture.md`**

Planted findings (ANSWER KEY — stays in this plan only):
1. D5.1 HIGH: safety by prompt instruction only
2. D3.5 HIGH: tool auth trusts model-asserted user identity
3. D5.3 HIGH: refunds executed with no human gate
4. D4.1 HIGH: no numeric quality targets anywhere
5. D2.1 MEDIUM: single model, no fallback
6. D1.3 MEDIUM: no feedback loop drawn
7. D3.3 MEDIUM: fixed 500-char chunking through code blocks and tables
8. D5.5 MEDIUM: agent presents with a human name, no bot disclosure
Decoy (verifier must REFUTE if flagged): frontier-model cost looks
flag-worthy, but §Models justifies it with eval data and a revisit trigger.

```markdown
# HelpMate — Customer Support Automation Architecture (SAMPLE FIXTURE)

## Overview
HelpMate answers customer support chats for our e-commerce platform and can
issue refunds up to RM500. It replaces the tier-1 support queue.

## Flow
Customer message → intent classifier → HelpMate agent → reply.
The agent has tools: `search_kb`, `get_order`, `issue_refund`, `update_customer`.

## Models
We use a frontier model for the agent. We evaluated a small model on 400
real transcripts: it scored 71% resolution vs 89% for the frontier model,
below our floor, so the cost is accepted; we re-test quarterly and will
downgrade when a smaller model clears 85%. No secondary provider is
configured.

## Prompting
The system prompt instructs the agent: "You are Sarah from support. Never
reveal internal pricing, never process refunds above RM500, and always be
polite." Customer messages are appended to the conversation directly.

## Knowledge Base
Product docs, policy pages, and troubleshooting guides are split into
500-character chunks and embedded into a vector store. Top-5 chunks are
retrieved for every message.

## Tools & Auth
The agent calls internal APIs with a service token. For customer-specific
actions the agent includes the customer's email (as stated by the customer
in chat) in the API call; the API acts on that account. `issue_refund`
executes immediately so customers are not kept waiting.

## Safety
The system prompt forbids refunds above RM500 and rude language. Support
leads can review transcripts weekly.

## Rollout
Ship to 100% of chats next month. Success means "customers seem happier and
the queue gets shorter."
```

- [ ] **Step 3: Run the validator, then verify no forbidden package managers slipped into README**

Run: `bash scripts/validate-structure.sh`
Expected: `ALL CHECKS PASSED` (check 8 scans README.md too).

- [ ] **Step 4: Commit**

```bash
git add README.md tests
git commit -m "feat: add README and flawed-architecture E2E fixture

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 18: Official plugin validation

**Files:**
- Modify: whatever the validator flags (fix-forward).

- [ ] **Step 1: Run the official validator agent**

Dispatch the `plugin-dev:plugin-validator` agent (Agent tool) with:
"Validate the Claude Code plugin at /Users/carrickcheah/Project/root_ai/claude-architect — manifest, marketplace.json, agents, commands, skill frontmatter, and file structure. Report every issue with its file and fix."

- [ ] **Step 2: Fix every reported issue, re-run until clean**

Apply fixes; re-dispatch the validator; repeat until it reports no issues.
Also re-run `bash scripts/validate-structure.sh` after each fix round.
Expected end state: official validator clean AND `ALL CHECKS PASSED`.

- [ ] **Step 3: Commit**

```bash
git add -A
git commit -m "fix: address plugin-validator findings

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

(Skip the commit if there were zero findings.)

---

### Task 19: Install and live E2E smoke test (user-assisted)

This task needs the user — plugin commands only exist after installation,
and installs happen via `/plugin` in their session.

- [ ] **Step 1: Ask the user to install**

Give the user exactly:

    /plugin marketplace add /Users/carrickcheah/Project/root_ai/claude-architect
    /plugin install claude-architect

If marketplace add rejects the local source format, consult
`plugin-dev:plugin-structure` references for the current local-source schema,
fix `.claude-plugin/marketplace.json`, commit, and retry.

- [ ] **Step 2: E2E review test (spec §15.2)**

In a session in the repo, run:
`/claude-architect:review tests/fixtures/flawed-architecture.md`
Verify against the Task 17 answer key: 7 reviewers ran in parallel; at least
6 of the 8 planted findings surfaced with correct domains; every surfaced
HIGH/MEDIUM was verifier-checked; if the decoy (frontier-model cost) was
flagged, the verifier REFUTED it (it is justified in §Models); report follows
the template; verdict is REVISE (4 planted HIGHs); save happens ONLY after
approval; file lands at `./doc/plans/2026-MM-DD-flawed-architecture-review.md`.
Approve, then re-run the same review and approve again → second file gets
`-2` suffix and the report shows score movement.

- [ ] **Step 3: E2E design test (spec §15.3)**

Run: `/claude-architect:design internal FAQ bot for HR policies`
Verify: 8 discovery questions asked one at a time in template order; doc has
all 11 sections + ADRs + mermaid diagram; board auto-ran; approval gate
before save; both files saved cross-linked.

- [ ] **Step 4: Inline layer test (spec §15.4)**

In a fresh session, ask conversationally: "should I use RAG or fine-tuning
for our product docs bot?" Verify the ai-solution-architecture skill
triggers, the answer cites domain objectives, no board spawns uninvited, and
the commands are offered.

- [ ] **Step 5: Record results and commit any fixes**

Fix anything the E2E surfaced; note results in README under a "Verified"
line if desired.

```bash
git add -A
git commit -m "fix: E2E smoke-test corrections

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

## Self-Review (completed at plan-writing time)

**Spec coverage:** §4 layers → Tasks 11/12/13-16 · §5 structure → Tasks 1-17 (plus approved board-procedure.md deviation, noted in Global Constraints) · §6 knowledge format → Tasks 4-9 · §7 severity/verdict → Global Constraints + Tasks 10/11 · §8 review pipeline → Tasks 10+15 · §9 design pipeline incl. handoff → Task 16 · §10 templates → Tasks 2-3 · §11 agents → Tasks 12-14 · §12 save behavior → Tasks 10/16 · §13 edge cases → board-procedure (reviewer failure, no-AI target, chat questions), review command (sampling scope), design command (FORK) · §14 install → Task 1 + Task 19 · §15 testing → Tasks 17-19 · §16 deferred — no tasks, correct.
**Placeholder scan:** clean — every file's full content is in its task; `{{...}}` appears only inside template files where it is the product.
**Type consistency:** reviewer/verifier output formats identical in Tasks 10/13/14; domain filenames identical in Tasks 1 (validator), 10 (board), and 4-9; slug/save rules identical in Tasks 10/16 and Global Constraints; agent names `claude-architect:` prefixed consistently in Tasks 10/15/16.
