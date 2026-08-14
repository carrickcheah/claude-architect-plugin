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
