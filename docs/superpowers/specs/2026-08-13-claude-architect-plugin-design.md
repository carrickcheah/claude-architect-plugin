# claude-architect Plugin — Design Spec

**Date:** 2026-08-13
**Status:** Approved design, pending implementation
**Owner:** Carrick Cheah

## 1. Overview

`claude-architect` is a Claude Code plugin that turns the AI Solution Architecture
curriculum (7 domains, 38 objectives) into a working design-and-review system.
It designs AI solution architectures through structured discovery, and reviews
architectures (documents, codebases, or ideas discussed in chat) with a parallel
review board that produces Well-Architected-style scored reports.

The plugin itself demonstrates the curriculum it teaches: it is an
evaluator-optimizer workflow (Anthropic, *Building Effective Agents*) — a
designer that generates and an independent review board that critiques in fresh
context, so the critic never grades its own homework.

**Quality bar:** result quality is the priority; agent cost is explicitly not a
constraint (user decision, 2026-08-13).

## 2. Goals

1. Design AI solution architectures from a business problem via fixed discovery
   questioning, producing an architecture doc + ADRs that address all 7 domains.
2. Review any of three target types against the 38 objectives:
   - architecture docs / plans / specs (markdown files)
   - existing codebases (infer the real architecture from code, then grade it)
   - proposals described conversationally in chat
3. Produce Well-Architected-style review reports: per-domain 0–10 scores with
   evidence, verified HIGH/MEDIUM/LOW findings, prioritized action plan.
4. Auto-save approved outputs to `./doc/plans/` — never without user approval.
5. Give lightweight inline architecture guidance in normal conversation (the
   skill layer), escalating to the full pipelines when the user asks.

## 3. Non-goals (v1)

- No CI/headless mode (a standalone Agent SDK app was considered and rejected).
- No hooks, no MCP servers.
- Not a general software-architecture reviewer — scope is AI/LLM solution
  architecture per the curriculum.
- No automatic writes of any kind without an explicit user approval gate.

## 4. Architecture — three layers

| Layer | Mechanism | Engages when | Depth |
|-------|-----------|--------------|-------|
| A — inline | `ai-solution-architecture` skill auto-triggers | Architecture topics arise in normal chat | Conversational, no agents |
| B — designer | `solution-architect` agent via `/claude-architect:design` | User wants a full architecture | 1 agent + auto-review chain |
| C — review board | 7 parallel `domain-reviewer` instances + `finding-verifier` pass via `/claude-architect:review` | User wants a formal review (also runs inside the design chain) | Full board |

The inline layer knows the commands exist and offers them when a chat
discussion warrants a formal design or review.

## 5. Plugin structure

```
claude-architect/
├── .claude-plugin/
│   ├── plugin.json                # manifest: name, version, description, keywords
│   └── marketplace.json           # local marketplace entry for installation
├── agents/
│   ├── solution-architect.md      # designer: discovery answers → architecture doc + ADRs
│   ├── domain-reviewer.md         # specialist: deep-reviews exactly ONE domain per instance
│   └── finding-verifier.md        # skeptic: adversarially verifies findings
├── commands/
│   ├── design.md                  # /claude-architect:design
│   └── review.md                  # /claude-architect:review
├── skills/
│   └── ai-solution-architecture/
│       ├── SKILL.md               # methodology core; auto-triggers on architecture topics
│       └── references/
│           ├── domain-1-solution-design.md
│           ├── domain-2-models-prompting.md
│           ├── domain-3-integration.md
│           ├── domain-4-evaluation.md
│           ├── domain-5-governance.md
│           ├── domain-6-stakeholder.md
│           ├── domain-7-developer-productivity.md
│           └── templates/
│               ├── architecture-doc.md
│               ├── adr.md
│               ├── review-report.md
│               └── discovery-questions.md
├── docs/superpowers/specs/        # this spec
└── README.md
```

Naming: kebab-case throughout. Commands are namespaced by the plugin:
`/claude-architect:design`, `/claude-architect:review`.

**Design decision — one reviewer definition, seven instances:** the review
board is 7 parallel specialist *instances* of a single `domain-reviewer.md`.
Each instance is spawned with one domain reference file; that file (review
questions, scoring anchors, red flags) is what makes it a specialist. This
gives identical depth to 7 bespoke agent files with 1/7th the maintenance.
Changing how a domain is reviewed = editing that domain's reference file.

## 6. Knowledge files (the 38 objectives)

Each `references/domain-N-*.md` expands every objective of that domain into
four parts, preserving the curriculum's one-liner as the opening principle:

```markdown
## Objective 1.4 — Select appropriate architectural patterns
> "Use the simplest thing that can finish the job, not the cleverest thing you own."

**Review questions:** Is there a stated reason this isn't a single augmented
LLM call? Was a workflow considered before an agent? ...

**Scoring anchors:** 0–3 agent-by-default, no justification · 4–6 pattern fits
but alternatives unexamined · 7–8 justified against a simpler option ·
9–10 justified + explicit trigger for when to revisit

**Red flags (auto-HIGH):** multi-agent system where a workflow passes eval ·
agent loop with no termination condition · ...

**Design guidance:** what the solution-architect must include to satisfy
this objective.
```

The same file serves all three layers: inline chat, the designer, and the
specialist reviewers. Target ~150–250 lines per domain file. `SKILL.md` itself
stays lean (~100 lines): the 7-domain map with one-liners, when to answer
inline vs suggest a command, and pointers into `references/`.

## 7. Severity and scoring model

**Severity:**
- **HIGH (HRI):** would cause an outage, breach, runaway cost, compliance
  violation, or user harm in production; or matches a red-flag pattern from a
  domain file.
- **MEDIUM (MRI):** materially degrades quality, cost, or velocity; or a stated
  objective is unaddressed with no mitigation.
- **LOW:** improvement opportunity; best-practice gap with limited blast radius.

**Domain score (0–10):** reviewer judgment across the domain's objectives using
the per-objective anchors — justified in prose, not a mechanical average.

**Overall verdict:** APPROVE (no HIGHs, avg ≥ 7) · APPROVE WITH CONDITIONS
(no HIGHs, avg ≥ 5) · REVISE (any HIGH, or avg < 5). Report headline shows the
verdict, average score, and HRI/MRI counts.

## 8. Review pipeline — `/claude-architect:review [target]`

Argument: path to a doc, path to a directory, or blank (review the
architecture discussed in chat).

1. **Scope (main loop).** Detect target type. Build an *evidence brief*:
   - Doc target: read the doc; list its claimed components.
   - Codebase target: locate the AI-relevant surface first (prompts, agent
     configs, model calls, RAG code, tool definitions, eval code) so reviewers
     don't search blind. If the codebase is large, sample this surface and
     record what was and wasn't examined.
   - Chat target: package the conversation's architecture description into a
     brief. If key facts are missing, ask 2–3 targeted questions *before*
     convening the board — never review guesses.
2. **Review board (7 parallel agents).** One `domain-reviewer` per domain,
   spawned in a single message. Each receives: the evidence brief, its domain
   reference file path, and the report contract. Each returns: domain score
   0–10 with justification, per-objective notes, and findings
   (severity + evidence quote + objective reference + recommended fix).
3. **Verification (parallel).** Every HIGH and MEDIUM finding goes to a
   `finding-verifier` instance prompted to REFUTE it against the actual target.
   Verdicts: CONFIRMED · REFUTED (killed) · DOWNGRADE (e.g. HIGH→MEDIUM, with
   reasoning). LOW findings skip verification.
4. **Synthesis (main loop).** Dedupe cross-domain findings (keep the copy in
   the domain whose objective the finding most directly violates; ties go to
   the lower domain number, others become cross-references), assemble the
   report from
   `templates/review-report.md`: scorecard, verdict, verified findings
   (HIGH→LOW), prioritized action plan, scope statement, and an appendix of
   refuted findings for transparency. If a previous review of the same target
   exists in `./doc/plans/`, show score movement per domain.
5. **Approval gate.** Present the report. On approval → save. On rejection →
   user says what's wrong; re-run synthesis or specific reviewers as needed.

## 9. Design pipeline — `/claude-architect:design [problem]`

1. **Discovery (main loop, interactive).** Fixed questionnaire from
   `templates/discovery-questions.md`, asked one at a time, same order every
   time (Domain 6: "ask them the same way every time"):
   1. Business problem and who it hurts
   2. Value pillar (efficiency / transformation / productivity / cost / performance SLA)
   3. Users and volume
   4. Data sources and sensitivity
   5. Latency and accuracy requirements
   6. Compliance and governance constraints
   7. Budget and existing-stack constraints
   8. Success metrics ("what good means, in numbers")

   Facts already stated by the user are confirmed (pre-filled as the
   recommended option), not re-asked from scratch.
2. **Generate (solution-architect).** Produces the architecture doc from
   `templates/architecture-doc.md` (sections in §10), justifying the pattern
   choice per *Building Effective Agents* — simplest pattern that passes.
3. **Auto-review.** The draft goes through review-pipeline steps 2–4 (full
   board + verification + synthesis).
4. **Revise (fresh solution-architect instance).** Receives draft + verified
   findings; fixes HIGHs and MEDIUMs. Loop back to step 3. Max 2 revision
   rounds; exit early when zero HIGHs remain. Any issues still open after
   round 2 are listed honestly in the doc's Risks section.
5. **Approval gate.** Present final doc + final scorecard. On approval → save
   both (architecture doc and its review report, cross-linked). Mid-pipeline,
   the designer asks the user only when it hits a genuine fork it cannot
   resolve from discovery answers (two valid patterns with a real trade-off).
6. **Handoff (Domain 6).** After saving, the command closes with the map for
   what's next — outside this plugin's scope: turn the approved architecture
   into an implementation plan (e.g. superpowers:writing-plans), execute it
   phase-by-phase with the user's existing simplify/review/test/commit
   workflow, and when built, run `/claude-architect:review <src-dir>` to
   verify the implementation still conforms to the approved architecture.
   The plugin never embeds or duplicates the implementation workflow itself.

## 10. Templates

**architecture-doc.md** sections:
1. Problem statement & business value (D1, D6)
2. Requirements & success metrics (D4, D6)
3. Architectural pattern & justification — workflow vs agentic vs augmented
   LLM (D1)
4. End-to-end architecture with mermaid diagram: input → processing → output →
   feedback loops (D1)
5. Models & prompting: model selection + fallback, prompt/context strategy,
   caching (D2)
6. Integration: minimal tool set, protocols (MCP/API/agent-to-agent), RAG
   design if applicable, authn/authz (D3)
7. Evaluation plan: metrics, datasets, A/B approach, observability (D4)
8. Governance & safety: guardrails, failure modes, human-in-the-loop,
   compliance, transparency (D5)
9. Operations & enablement: team tooling, debugging, runbooks (D7)
10. ADRs (one per major decision)
11. Risks & open questions

**adr.md:** Context · Decision · Who decided · Alternatives considered ·
Consequences · How to undo (Domain 6: "why you chose it, who decided, and how
to undo it").

**review-report.md:** Header (target, date, scope examined / not examined) ·
Verdict + average score + HRI/MRI counts · Scorecard table (7 domains × score ×
one-line rationale) · Verified findings by severity, each with domain,
objective ref, evidence quote, why it matters, recommended fix · Prioritized
action plan · Score movement vs previous review (if any) · Appendix: refuted
findings.

**discovery-questions.md:** the 8 questions above with answer options and
follow-up prompts per question.

## 11. Agents

All agents omit the `model:` frontmatter field — they inherit the session
model (pinning would silently downgrade future sessions). All follow the
official subagent format: frontmatter `name`, `description` (with worked
invocation examples), plus body instructions.

**solution-architect**
- Role: produce or revise an architecture doc from discovery answers and,
  in revision mode, verified review findings.
- Tools: Read, Glob, Grep, WebSearch, WebFetch. No Write/Edit/Bash — it
  returns doc content; the command owns presentation and saving (Domain 3:
  fewest tools it needs).
- Output contract: complete architecture doc markdown following the template.

**domain-reviewer**
- Role: review exactly one domain. Spawned with: evidence brief, domain
  reference file path, output contract.
- Tools: Read, Glob, Grep, WebSearch, WebFetch (web access lets it verify
  claims like model capabilities against current docs).
- Output contract: domain score + justification, per-objective notes,
  findings list (severity, evidence quote, objective ref, recommended fix).

**finding-verifier**
- Role: adversarially verify one finding; prompted to REFUTE it against the
  target evidence.
- Tools: Read, Glob, Grep, WebFetch.
- Output contract: CONFIRMED / REFUTED / DOWNGRADE + reasoning.

## 12. Save behavior

- Directory: `./doc/plans/` (relative to the project where the command runs;
  note singular `doc` — user-specified). Created automatically on first save.
- Names: `YYYY-MM-DD-<slug>-review.md` and `YYYY-MM-DD-<slug>-architecture.md`;
  the slug is a short kebab-case name derived from the target filename or the
  problem statement (e.g. `support-bot`). Same-day duplicate → `-2` suffix.
- Nothing is saved without explicit approval at the gate. Rejection loops back
  into revision, not into saving.
- Design pipeline saves two cross-linked files (doc + its review report).

## 13. Error handling & edge cases

- **Missing `./doc/plans/`** → create it silently.
- **Large codebase** → sample the AI-relevant surface; the report's scope
  section states explicitly what was and wasn't examined. No silent truncation.
- **Chat review with insufficient context** → ask 2–3 targeted questions
  first; never convene the board on guesses.
- **Reviewer instance fails/returns garbage** → re-spawn once; if it fails
  again, the report marks that domain "not assessed" loudly rather than
  fabricating a score.
- **Design fork the designer can't resolve** → ask the user (AskUserQuestion),
  don't guess.
- **Review of a target with zero AI components** → say so and stop; don't
  force the rubric onto a non-AI system.

## 14. Installation & distribution

- The repo is a git repository and a single-plugin local marketplace:
  `.claude-plugin/marketplace.json` lists this plugin with a local source, so
  installation is `/plugin marketplace add <repo-path>` then
  `/plugin install claude-architect`. Exact manifest fields follow the
  official `plugin-dev:create-plugin` scaffold at implementation time.
- Shareable with the team by pushing the repo and adding the marketplace from
  the git URL.

## 15. Testing

1. **Structural validation** — run the official `plugin-dev:plugin-validator`
   agent: manifest validity, component discovery, naming, frontmatter.
2. **Fixture review (E2E)** — a deliberately flawed sample architecture doc
   (known planted issues across domains, e.g. no eval plan, unauthenticated
   tool access, agent-where-workflow-suffices). Assert: board runs 7 reviewers,
   planted HIGHs are found and survive verification, report follows the
   template, save lands in `./doc/plans/` only after approval, `-2` suffix on
   same-day re-save.
3. **Design flow (E2E)** — run `/claude-architect:design` with quick answers
   for a small sample system. Assert: all 8 discovery questions asked in
   order, doc contains all 11 sections + ADRs + mermaid diagram, auto-review
   ran, approval gate before save.
4. **Inline layer** — mention an architecture question in chat; assert the
   skill triggers and offers commands without spawning the board uninvited.

## 16. Future extensions (explicitly deferred)

- Headless/CI review mode via Agent SDK (rejected for v1).
- `--deep` per-objective fan-out (38 reviewers) if domain-level board proves
  too coarse.
- Score-trend dashboard across saved reviews.
