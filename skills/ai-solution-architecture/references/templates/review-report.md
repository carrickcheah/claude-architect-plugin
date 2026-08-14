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
