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

## Stage 2 — Dedupe, then verify HIGH and MEDIUM findings (parallel)

FIRST dedupe across seats — seven reviewers often report the same underlying
defect: keep the copy in the domain whose objective it most directly
violates (ties go to the lower domain number); the other copies become
cross-reference lines. Verifying duplicates wastes a verifier per copy.

Then, for EVERY surviving HIGH and MEDIUM finding, spawn one
claude-architect:finding-verifier agent (all in one message, parallel).
Each receives: the finding verbatim, the target descriptor, and the
evidence brief. Verifier output format:

    VERDICT: CONFIRMED | REFUTED | DOWNGRADE-TO-MEDIUM | DOWNGRADE-TO-LOW
    REASONING: <max 5 lines>

Apply verdicts: REFUTED findings move to the report's refuted appendix with
the reasoning. DOWNGRADE adjusts severity (a downgraded-to-MEDIUM finding is
NOT re-verified). LOW findings skip verification entirely.

## Stage 3 — Synthesize

1. Route out-of-domain observations to their proper domain's findings ONLY
   if that domain's reviewer missed them; mark them "(routed)". Routed
   observations at HIGH/MEDIUM severity must also pass Stage 2 verification.
   (Cross-seat deduplication already happened at Stage 2 entry.)
2. Verdict per the global rules: APPROVE (no HIGHs, avg ≥ 7) · APPROVE WITH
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
If the session is non-interactive (AskUserQuestion unavailable, e.g.
headless), present the report, state plainly that nothing was saved, and
end — the gate fails closed; approval can happen in a later interactive or
resumed session.

On approve: create ./doc/plans/ if missing; save as
./doc/plans/YYYY-MM-DD-<slug>-review.md (today's date; slug = short
kebab-case name of the target file or system; if that exact filename exists,
append -2, then -3). Confirm the saved path to the user.

On revise: ask what is wrong; re-run only the affected stages (a disputed
finding → its verifier; a missed area → that domain's reviewer; presentation
issues → synthesis only).
