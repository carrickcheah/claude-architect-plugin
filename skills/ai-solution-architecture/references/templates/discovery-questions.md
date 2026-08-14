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
