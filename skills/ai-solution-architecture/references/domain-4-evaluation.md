# Domain 4 — Evaluation, Testing & Optimization

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 4.1 Define evaluation metrics
> Decide what "good" means, in numbers, before you are tempted to move the line.

**Check:** Are metrics defined across all five axes — accuracy/quality,
latency, cost, safety, security — with numeric targets? Were targets set
BEFORE launch (design-time), with a stated baseline?
**Anchors:** 0-3 no numeric targets · 4-6 quality target only, others
missing · 7-8 all axes with numbers · 9-10 + baselines + who owns each
number
**Red flags (auto-HIGH):** production system (or plan to ship) with zero
numeric quality target — success is whatever it does
**Design:** metric table: axis → metric → target → baseline → owner; freeze
it in an ADR.

## 4.2 Design evaluation datasets and test frameworks
> Write a real exam paper, in the language your customers actually type.

**Check:** Does the eval set come from real or realistic user inputs (typos,
slang, mixed languages your users use) rather than developer-phrased
prompts? Does it include edge cases and adversarial inputs? Is the
methodology mixed (programmatic assertions + LLM-judge + human calibration)?
Is the judge calibrated against human labels?
**Anchors:** 0-3 demo happy-path only · 4-6 realistic set, single method ·
7-8 realistic + edge/adversarial + mixed methods · 9-10 + judge calibration
+ dataset refresh from production failures
**Red flags (auto-HIGH):** eval set is entirely synthetic developer
phrasing for a customer-facing system; LLM-judge never checked against
human judgment
**Design:** dataset sources + sizes; the split (happy/edge/adversarial);
methods per metric; judge calibration plan.

## 4.3 Conduct A/B testing and iterative improvements
> Change one thing. Measure. Keep it or throw it away.

**Check:** Is there a change process: one variable at a time, measured
against the eval set before keep/rollback? Are prompt versions tracked so
results attribute to a specific change?
**Anchors:** 0-3 untracked edits straight to prod · 4-6 informal
before/after checks · 7-8 one-variable discipline + version tracking ·
9-10 + production A/B or shadow traffic for big changes
**Red flags (auto-HIGH):** prompt+model+retrieval changed together with no
attribution possible; changes shipped without running the eval set
**Design:** change protocol: branch → one change → eval → compare → keep or
revert; version every prompt.

## 4.4 Diagnose system issues
> When it is wrong, find the real cause. The loudest symptom is rarely the culprit.

**Check:** Is there a failure taxonomy (prompt failure vs hallucination vs
retrieval miss vs model mismatch vs tool error) and a diagnosis path that
reproduces the failure before fixing? Are production failures captured into
the eval set?
**Anchors:** 0-3 fix-by-vibes prompt tweaking · 4-6 ad-hoc but reproduces
first · 7-8 taxonomy + repro discipline · 9-10 + failures auto-captured to
eval set with routing to the right layer
**Red flags (auto-HIGH):** no way to reproduce a reported failure (no
logging of inputs that produced it)
**Design:** failure taxonomy table: symptom → likely layers → how to
isolate; capture path from production failure to eval case.

## 4.5 Optimize token usage, latency, and cost-performance
> Make it cheaper without making it worse, and prove which one you moved.

**Check:** Is there a measured baseline (tokens, latency, cost per request)
before optimizing? Is every optimization validated against the eval set
(quality held) with before/after numbers?
**Anchors:** 0-3 blind optimization or none · 4-6 optimized, quality
unverified · 7-8 baseline + verified optimizations · 9-10 + standing
cost/latency budget alerts against regression
**Red flags (auto-HIGH):** cost cut (smaller model, trimmed context) shipped
with no quality re-measure
**Design:** baseline table; optimization candidates ranked by expected
saving; verification rule: no optimization lands without eval pass.

## 4.6 Monitor system performance using logging and observability
> Keep notes you can actually search at 2am, when something is wrong.

**Check:** Are logs structured and searchable (request id, user segment,
model, version, latency, tokens, verdicts)? Are there dashboards for the 4.1
metrics and alerts on drift/regression? Can an operator go from a complaint
to the exact request trace?
**Anchors:** 0-3 unstructured prints · 4-6 structured logs, no
dashboards/alerts · 7-8 dashboards + alerts on metric drift · 9-10 +
complaint-to-trace lookup documented as a runbook
**Red flags (auto-HIGH):** no alerting on quality/safety regression for a
production system — drift discovered by customers
**Design:** log schema; dashboard list; alert thresholds tied to 4.1
targets; complaint-to-trace procedure.
