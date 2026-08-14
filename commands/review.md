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
