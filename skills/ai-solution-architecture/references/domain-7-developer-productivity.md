# Domain 7 — Developer Productivity & Operational Enablement

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 7.1 Configure foundation model tools and environments for teams
> Make the tools work the same way for everyone. Enforce it, do not just ask nicely.

**Check:** Is AI tooling configuration (assistant config files, permissions,
MCP allowlists, prompts/skills) shared and versioned in the repo rather than
per-developer? Is consistency ENFORCED (checked-in config, hooks, CI)
rather than requested?
**Anchors:** 0-3 every dev configures alone · 4-6 shared docs, voluntary
adoption · 7-8 versioned shared config · 9-10 + enforcement (hooks/CI
verify) and an onboarding path
**Red flags (auto-HIGH):** security-relevant tool permissions (what the AI
may execute/access) left to individual developer discretion
**Design:** committed config set; what enforces it; onboarding = clone and
go.

## 7.2 Improve developer workflows using AI-assisted tooling
> Build faster with AI without lowering the bar for what ships.

**Check:** Do quality gates (review, tests, typecheck, lint) apply to
AI-written code exactly as to human code? Are AI-assisted steps integrated
into the workflow (not a side channel that bypasses it)?
**Anchors:** 0-3 AI output merges unreviewed · 4-6 gates exist, AI paths
sometimes bypass · 7-8 same gates for all code · 9-10 + AI leverage measured
(cycle time) with quality held
**Red flags (auto-HIGH):** AI-generated changes with a path to production
that skips review or tests
**Design:** one pipeline for all code; where AI assists in it; the gates
that never move.

## 7.3 Support debugging and operational issue resolution
> Fix it with a button, not by logging into the server at midnight.

**Check:** Are the top operational failures diagnosable/fixable through
tooling (runbook + one-command diagnostics, replay, safe restart) rather
than ad-hoc server access? Is there a documented path from alert to action?
**Anchors:** 0-3 SSH-and-poke operations · 4-6 runbooks exist for some
failures · 7-8 runbook + tooling for the top failure modes · 9-10 + safe
self-service remediation for the most common ones
**Red flags (auto-HIGH):** routine diagnosis requires production
shell/database access — every incident is a security exception
**Design:** top-5 failure runbook: symptom → diagnostic command → remedy;
what is a button vs a human.
