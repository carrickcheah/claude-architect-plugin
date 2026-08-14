# Domain 1 — Solution Design & Architecture

Reviewer: grade only this domain. Score 0-10 across the six objectives using
the anchors; justify in prose, not a mechanical average. Anything matching a
red flag is a HIGH finding.

## 1.1 Translate business problems into model-based AI solutions
> Start with what hurts the customer, not with what the technology can do.

**Check:** Is the problem stated as customer/business pain before any
technology appears? Does every architectural element trace back to that pain?
Is there evidence AI is actually needed (vs a query, a form, or a rule)?
**Anchors:** 0-3 solution-first, no problem statement · 4-6 problem stated
but solution partly untethered from it · 7-8 clear pain → solution trace ·
9-10 trace + explicit "why AI at all" justification
**Red flags (auto-HIGH):** architecture opens with the technology ("we use a
multi-agent system") and the customer pain is nowhere stated
**Design:** open the doc with the pain in plain words; justify AI against the
non-AI alternative.

## 1.2 Align solutions to business value pillars
> Every feature must pay the business back in something it can actually count.

**Check:** Is a value pillar named (efficiency / transformation /
productivity / cost / performance SLA)? Is there a countable metric with a
current baseline and an expected movement? Does each major feature map to it?
**Anchors:** 0-3 no pillar, no metric · 4-6 pillar named, metric vague or
baseline missing · 7-8 pillar + numeric metric · 9-10 pillar + metric +
baseline + per-feature mapping
**Red flags (auto-HIGH):** no measurable payback anywhere in the doc
**Design:** state pillar + metric + baseline in section 1; drop features that
map to no pillar.

## 1.3 Design end-to-end architectures
> Draw the whole journey: message in, answer out, and how it learns from it.

**Check:** Is the full path drawn — input → processing → output → feedback?
Is there a feedback loop at all (how the system improves from production)?
Are failure paths drawn for each stage, not just the happy path?
**Anchors:** 0-3 fragment only, no diagram · 4-6 happy path drawn, no
feedback loop or failure paths · 7-8 full loop incl. feedback · 9-10 full
loop + failure paths + human touchpoints marked
**Red flags (auto-HIGH):** no feedback loop — the system can never learn
from its mistakes; a stage whose failure silently loses user input
**Design:** mermaid diagram with all four segments; mark every human
touchpoint and every failure route.

## 1.4 Select appropriate architectural patterns
> Use the simplest thing that can finish the job, not the cleverest thing you own.

**Check:** Is the pattern named (augmented LLM / workflow: chain, routing,
parallelization, orchestrator-worker, evaluator-optimizer / agent)? Is it
justified against the NEXT-SIMPLER option? Is there a stated trigger for
revisiting the choice? (Reference: Anthropic, Building Effective Agents.)
**Anchors:** 0-3 agent-by-default, no justification · 4-6 pattern fits but
alternatives unexamined · 7-8 justified vs next-simpler option · 9-10
justified + explicit revisit trigger
**Red flags (auto-HIGH):** agent loop with no termination condition;
multi-agent system where a single workflow would pass the stated evals
**Design:** climb the ladder explicitly: single call → workflow → agent,
justifying each step up; write the revisit trigger into the ADR.

## 1.5 Apply decomposition techniques
> Take one problem too big to think about and cut it into pieces small enough to be sure about.

**Check:** Is the problem cut into independently verifiable pieces? Does each
piece have one job and a testable contract? Are the seams clean (piece A
changeable without breaking B)?
**Anchors:** 0-3 monolith, one prompt does everything · 4-6 pieces exist but
boundaries blur / shared hidden state · 7-8 clean pieces with contracts ·
9-10 contracts + each piece independently evaluable
**Red flags (auto-HIGH):** one prompt responsible for 4+ distinct jobs where
a failure cannot be attributed to a piece
**Design:** name each piece, its single job, its input/output contract, and
how it is tested alone.

## 1.6 Design multi-agent systems and orchestration
> One boss reads the job and hands it to exactly one worker.

**Check:** If multi-agent: is there a single orchestrator that owns routing?
Does each worker have exactly one responsibility? Is inter-agent
communication through defined handoffs (not shared mutable state)? Is
multi-agent justified at all per 1.4?
**Anchors:** 0-3 agents call agents freely, no orchestrator · 4-6
orchestrator exists but workers overlap · 7-8 clean boss/worker with defined
handoffs · 9-10 + per-worker failure isolation (one worker failing degrades,
not destroys) — or N/A justified because a simpler pattern was chosen
**Red flags (auto-HIGH):** peer-to-peer agent webs with no owner; two agents
writing the same state; unbounded agent-spawning
**Design:** one orchestrator; one worker per job; explicit handoff contracts;
a failure policy per worker.
