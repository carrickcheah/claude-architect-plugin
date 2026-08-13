# Domain 6 — Stakeholder Communication & Lifecycle Management

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 6.1 Conduct structured discovery and requirement gathering
> Ask the right questions before you build and ask them the same way every time.

**Check:** Is there a discovery record (problem, users, data, constraints,
success numbers) that the architecture traces back to? Was it gathered by a
repeatable protocol rather than improvised?
**Anchors:** 0-3 no discovery record · 4-6 partial notes, gaps in
constraints or metrics · 7-8 full record, architecture traceable to it ·
9-10 + open questions explicitly tracked with owners
**Red flags (auto-HIGH):** build underway with no recorded answers on data
sensitivity, success metrics, or compliance constraints
**Design:** run the fixed questionnaire; keep the answers in the doc;
architecture sections cite the answers they derive from.

## 6.2 Communicate architectural decisions and trade-offs
> Write down why you chose it, who decided, and how to undo it.

**Check:** Does every major decision (pattern, model, retrieval, HITL
boundary) have an ADR with context, alternatives, who decided, consequences,
and an undo path?
**Anchors:** 0-3 no decision records · 4-6 decisions listed, no
alternatives/undo · 7-8 full ADRs for majors · 9-10 + superseded ADRs kept
as history
**Red flags (auto-HIGH):** a majority of major decisions have no recorded
rationale — the next person inherits opinions, not reasons
**Design:** one ADR per major decision using the template; undo path
mandatory.

## 6.3 Manage stakeholder feedback loops and expectation alignment
> Agree what good service means, then actually measure whether you gave it.

**Check:** Are SLAs/SLOs agreed in numbers (availability, latency, quality)
and is each one actually measured by the observability plan? Is there a
review cadence with stakeholders and a feedback intake path?
**Anchors:** 0-3 no agreed service definition · 4-6 SLA stated, unmeasured ·
7-8 SLA measured + review cadence · 9-10 + error budget or equivalent
consequence policy
**Red flags (auto-HIGH):** promised SLA with no measurement mechanism —
compliance is unknowable
**Design:** SLA table: promise → number → how measured → review cadence.

## 6.4 Document architectures and provide implementation guidance
> Leave a map for the next person, and make sure the map survives the handover.

**Check:** Do the architecture doc and runbooks exist where the next person
will look, and do they match what is (or will be) built? Is implementation
guidance concrete enough to start without the author present?
**Anchors:** 0-3 knowledge lives in heads · 4-6 docs exist, drift or gaps ·
7-8 current docs + concrete guidance · 9-10 + doc updates wired into the
change process so drift can't accumulate
**Red flags (auto-HIGH):** documentation contradicts the described system in
load-bearing places (wrong flow, wrong authority, wrong limits)
**Design:** doc set: architecture doc + runbook + onboarding note; update
step included in the change protocol.

## 6.5 Support lifecycle phases
> Follow the work all the way through, with a written place to stop at every step.

**Check:** Are the phases (discovery → design → handoff → monitoring →
iteration) defined with entry/exit criteria — a written place to stop and
check at each? Is post-launch iteration planned (who watches the metrics,
who owns changes)?
**Anchors:** 0-3 build-and-abandon plan · 4-6 phases implied, no gates ·
7-8 phase gates with criteria · 9-10 + named owners per phase incl.
post-launch
**Red flags (auto-HIGH):** no monitoring/iteration ownership after launch —
the system is unowned the day it ships
**Design:** phase table: phase → exit criteria → owner; post-launch
ownership named.
