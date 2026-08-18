<div align="center">

# claude-architect

**An AI Solution Architecture designer and review board for Claude Code.**

*Design AI systems through structured discovery. Review them with a 7-specialist board that verifies its own findings before you ever see them.*

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)](https://github.com/carrickcheah/claude-architect-plugin/tags)
[![Claude Code Plugin](https://img.shields.io/badge/Claude%20Code-plugin-8A2BE2.svg)](https://code.claude.com/docs)

</div>

---

## Why

Most AI architectures fail in predictable ways: the agent trusts whoever it's talking to, safety lives only in the system prompt, "good" is never defined in numbers, and nobody wrote down why any decision was made. This plugin encodes the **AI Solution Architecture framework — 7 domains, 38 objectives** — into Claude Code so those failures get caught *before* they ship:

- **Designing something new?** A fixed discovery interview extracts the business problem, constraints, and numeric success targets — then a designer agent produces a full architecture doc that a review board grades *before you see it*.
- **Reviewing something that exists?** Seven parallel domain specialists grade a doc, a codebase, or an idea from chat, every high- and medium-severity finding is adversarially verified, and you get a [Well-Architected](https://aws.amazon.com/architecture/well-architected/)-style scored report.
- **Just thinking out loud?** The skill layer (a knowledge module that loads automatically when architecture comes up in chat — no command needed) answers inline, citing the framework's objectives by number.

## Install

From GitHub (recommended — one-time, works in every project):

```
/plugin marketplace add carrickcheah/claude-architect-plugin
/plugin install claude-architect@claude-architect-marketplace
```

Or from a local clone:

```
/plugin marketplace add /path/to/claude-architect-plugin
/plugin install claude-architect@claude-architect-marketplace
```

The install target differs from the repo name because the marketplace registers under `claude-architect-marketplace` — the name set in [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json).

Both commands also work from the shell: `claude plugin marketplace add …` / `claude plugin install …`. Restart Claude Code (or open a new session) to load the commands.

**Requirements:** Claude Code with plugin support — run `claude plugin --help`; if it errors, update Claude Code first. The plugin is pure markdown, no runtime dependencies. (`bun` is only needed for the dev validation script.)

## Quick start

| You want | Run |
|----------|-----|
| Design a new AI system | `/claude-architect:design customer support bot for our ERP` |
| Review an architecture doc or plan | `/claude-architect:review docs/my-architecture.md` |
| Review what a codebase *actually* built | `/claude-architect:review ./src` |
| Review an idea discussed in this chat | `/claude-architect:review` |
| Quick guidance, no ceremony | Just talk architecture — the skill auto-triggers |

Everything a pipeline produces is saved to `./doc/plans/` in the project where you run it — **and only after you explicitly approve at the end**. Nothing is ever written without your sign-off.

**Set expectations before you run one:** a full review spawns 7 reviewer subagents plus roughly one verifier per high/medium finding — in live runs that's ~15 minutes of session time. The design pipeline can run the whole board up to 3 times (draft + 2 revision rounds) and can take an hour or more on a complex system. The inline skill layer costs nothing extra.

## The 7 domains · 38 objectives

| # | Domain | Objectives | Essence |
|---|--------|-----------|---------|
| 1 | Solution Design & Architecture | 6 | Start from what hurts the customer; use the simplest pattern that finishes the job |
| 2 | Models, Prompting & Context | 5 | The cheapest brain that is good enough — and always keep a spare |
| 3 | Integration | 8 | Fewest tools; verify identity outside the model — never let the AI tell you who it is |
| 4 | Evaluation, Testing & Optimization | 6 | Decide what "good" means, in numbers, before you're tempted to move the line |
| 5 | Governance, Safety & Risk | 5 | Enforce hard prohibitions in code, not just the prompt; disclose that users are talking to a bot |
| 6 | Stakeholder & Lifecycle | 5 | Write down why, who decided, and how to undo it; leave a map that survives handover |
| 7 | Developer Productivity & Ops | 3 | Same tools for everyone, enforced; fix incidents with a button, not midnight SSH |

Every objective is expanded in [`skills/ai-solution-architecture/references/`](skills/ai-solution-architecture/references/) into four parts: **review questions** (what the board checks), **scoring anchors** (what 0–3 / 4–6 / 7–8 / 9–10 look like), **red flags** (patterns that are automatically HIGH), and **design guidance** (what the designer must include). The domain files are the single source of truth — the reviewer agents load them at runtime, so tuning how a domain is reviewed means editing one markdown file.

## The review pipeline

```mermaid
flowchart TD
    T["Target: doc, codebase, or chat proposal"] --> S["1 · Scope<br/>build the evidence brief"]
    S --> B["2 · Review board<br/>7 domain-reviewer agents in parallel<br/>one per domain, each with its own rubric"]
    B --> D["3 · Dedupe cross-seat findings"]
    D --> V["4 · Adversarial verification<br/>one finding-verifier per HIGH/MEDIUM,<br/>prompted to REFUTE it"]
    V --> Y["5 · Synthesis<br/>scorecard · verdict · action plan<br/>refuted-findings appendix"]
    Y --> G{"6 · Approval gate"}
    G -- approve --> W["saved to ./doc/plans/"]
    G -- revise --> B
```

**What you get back:**

- **Scorecard** — each of the 7 domains scored 0–10 with a one-line rationale; re-reviews of the same target show per-domain score movement (the Well-Architected "high-risk issues to zero" loop)
- **Verdict** — `APPROVE` (no HIGHs, avg ≥ 7) · `APPROVE WITH CONDITIONS` (no HIGHs, 5 ≤ avg < 7) · `REVISE` (any HIGH, or avg < 5)
- **Verified findings** — HIGH / MEDIUM / LOW, each with an exact evidence quote, why it matters in production, and a specific fix
- **Prioritized action plan** — HIGHs first, each step mapped to the findings it closes
- **Refuted-findings appendix** — everything the verifiers killed, with reasons, so you can trust what survived

**Severity model:** HIGH = would cause an outage, breach, runaway cost, compliance violation, or user harm in production (or matches a domain red-flag pattern). MEDIUM = materially degrades quality, cost, or velocity. LOW = improvement opportunity.

## The design pipeline

```mermaid
flowchart TD
    A["/claude-architect:design problem"] --> Q["1 · Discovery<br/>8 fixed questions, one at a time<br/>numeric success targets required"]
    Q --> GEN["2 · Generate<br/>solution-architect agent drafts the doc"]
    GEN --> BR["3 · Auto-review<br/>the full board grades the draft"]
    BR --> R{"HIGHs found?"}
    R -- "yes (max 2 rounds)" --> REV["Revise<br/>fresh designer instance fixes findings"]
    REV --> BR
    R -- no --> P["4 · Approval gate<br/>doc + its scorecard, in full"]
    P -- approve --> SV["Both files saved, cross-linked:<br/>…-architecture.md + …-review.md"]
    SV --> H["5 · Handoff<br/>implementation plan → build → conformance re-review"]
```

The discovery interview asks the same 8 questions every time (Domain 6.1: *"ask the right questions before you build and ask them the same way every time"*): business problem → value pillar → users & volume → data & sensitivity → latency & accuracy → compliance & approvals → budget & stack → **success metrics in numbers**. Facts you already stated are confirmed, not re-asked. The interview refuses to proceed until at least one numeric target is committed.

The produced architecture doc has 11 sections covering all 7 domains — including a mermaid end-to-end diagram, a pattern choice justified against the next-simpler option (per Anthropic's *Building Effective Agents*), model selection with a named fallback, and an **ADR for every major decision**: why, who decided, alternatives, and how to undo it.

This design→review→revise chain is itself Anthropic's **evaluator-optimizer** workflow pattern: the designer never grades its own homework, and the reviewer meets every draft with fresh eyes.

One scope note: step 5 in the diagram is printed guidance, not automation — implementation happens with your own tools and workflow. When you've built it, run `/claude-architect:review <src-dir>` to verify the implementation still conforms to the approved architecture.

## How the board stays honest

Findings you can't trust are worse than no findings. Four mechanisms keep the reports clean:

1. **Independent specialists.** Each of the 7 reviewers sees only its own domain rubric and the evidence — no deference to the design's author or the other seats. Every finding must carry an exact evidence quote; a claim without quotable evidence is not a finding.
2. **Adversarial verification.** Every HIGH and MEDIUM finding goes to a verifier whose only job is to *refute* it — evidence exists? addressed elsewhere? severity inflated? premise outdated? Verdicts: `CONFIRMED`, `REFUTED` (killed, shown in the appendix), or `DOWNGRADE`.
3. **Fail honest.** If a reviewer fails twice, its domain is reported as **"not assessed"** — never a fabricated score — and the verdict is capped accordingly.
4. **Fail closed.** The approval gate cannot be bypassed: in non-interactive sessions it presents the report, states that nothing was saved, and stops.

**Tested end-to-end:** in live runs, the board found **8/8 deliberately planted flaws** in [`tests/fixtures/flawed-architecture.md`](tests/fixtures/flawed-architecture.md) (plus ~40 legitimate issues beyond the answer key), correctly *declined* to flag a decoy that the fixture justifies with eval data, and verifiers downgraded 9 findings with documented reasoning instead of rubber-stamping. The full design pipeline ran a 3-round board loop over a 1,800-line generated architecture with the gate holding throughout. Reproduce it yourself: `/claude-architect:review tests/fixtures/flawed-architecture.md`.

## Components

```
claude-architect-plugin/
├── .claude-plugin/
│   ├── plugin.json                     # manifest (v1.0.0, MIT)
│   └── marketplace.json                # single-plugin marketplace
├── commands/
│   ├── design.md                       # /claude-architect:design
│   └── review.md                       # /claude-architect:review
├── agents/
│   ├── solution-architect.md           # designer — produces/revises architecture docs
│   ├── domain-reviewer.md              # board seat — reviews exactly ONE domain per instance
│   └── finding-verifier.md             # skeptic — tries to refute each finding
├── skills/
│   └── ai-solution-architecture/
│       ├── SKILL.md                    # inline layer — auto-triggers on architecture talk
│       └── references/
│           ├── domain-1…7-*.md         # the 38 objectives: rubrics, anchors, red flags
│           ├── board-procedure.md      # shared review pipeline (both commands execute it)
│           └── templates/              # architecture-doc, ADR, review-report, discovery Qs
├── evals/                              # eval cases for `claude plugin eval` (early access)
├── tests/fixtures/                     # flawed-architecture.md — E2E fixture, 8 planted flaws
├── scripts/validate-structure.sh       # structural validator (runs in CI)
└── .github/workflows/validate.yml      # CI: validation on pushes to main + PRs
```

**Design principles worth stealing:** the board is 7 parallel *instances* of one `domain-reviewer` definition — each becomes a specialist by loading a different domain file, so there's one prompt to maintain instead of seven. All agents are read-only (`Read, Glob, Grep, Web*` — no Write/Edit/Bash): the command owns presentation, approval, and saving. And no agent pins a `model:`, so the plugin always runs on your session's model.

## Development

```bash
# structural validation (manifest, frontmatter, objective counts, templates)
bash scripts/validate-structure.sh

# official manifest validation
claude plugin validate .

# eval suite (requires `claude plugin eval` early access — without it the
# command prints an early-access notice and exits; the two validators above
# need no special access)
claude plugin eval claude-architect@claude-architect-marketplace
```

Releases are tagged `claude-architect--vX.Y.Z` via `claude plugin tag`. CI runs the structural validator on every push to `main` and on every pull request.

## Acknowledgements

- Architectural patterns and the workflow/agent distinction follow Anthropic's [*Building Effective Agents*](https://www.anthropic.com/engineering/building-effective-agents).
- The scored, pillar-based review format is inspired by the [AWS Well-Architected](https://aws.amazon.com/architecture/well-architected/) review process (per-domain scores, high-risk issues driven to zero across re-reviews).

## License

[MIT](LICENSE) © Carrick Cheah
