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
