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
If AskUserQuestion is unavailable (non-interactive session), ask the same
question in plain text with its options and END YOUR TURN — the answer
arrives when the session is resumed; never invent answers to skip ahead.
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
   on the draft. Write the draft to a temp file first and pass its PATH as
   the target descriptor (large drafts inline in seven agent prompts break
   the seats); evidence brief: the discovery answers + the draft path.
   Do NOT run Stage 4 (no save yet).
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
back to this gate). If AskUserQuestion is unavailable, ask in plain text
and end the turn — the gate fails closed until an explicit approval arrives
on resume; NEVER save without it.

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
