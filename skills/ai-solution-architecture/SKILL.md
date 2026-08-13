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
