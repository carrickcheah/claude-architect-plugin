# Domain 3 — Integration

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 3.1 Evaluate tool/agent configuration for capability bloat
> Hand it the fewest tools it needs. Every extra tool is another way to get hurt.

**Check:** Is every tool justified by a required task? Are write/destructive
tools separated from read tools and granted only where needed? Would removing
any tool break a stated requirement (if not, why is it there)?
**Anchors:** 0-3 kitchen-sink toolset · 4-6 mostly needed, some unjustified ·
7-8 every tool justified · 9-10 + least-privilege split (read vs write vs
admin) per task
**Red flags (auto-HIGH):** destructive/admin tools granted where read-only
meets the requirement; a tool nothing in the doc uses
**Design:** tool inventory table: tool → task that needs it → privilege
level; default deny.

## 3.2 Evaluate connection protocols
> Choose the pipe by who you trust at the other end of it.

**Check:** Is the protocol per integration (MCP / direct API / CLI /
agent-to-agent) chosen by trust boundary and lifecycle, not fashion? Are
third-party connections treated as untrusted (validated, sandboxed,
credentialed)?
**Anchors:** 0-3 protocol unstated or arbitrary · 4-6 stated, trust
boundaries unexamined · 7-8 protocol matched to trust boundary · 9-10 +
explicit failure/timeout policy per connection
**Red flags (auto-HIGH):** unauthenticated or auto-trusted third-party MCP
server / tool endpoint in a production path
**Design:** per integration: protocol + trust level + auth + failure policy.

## 3.3 Design a RAG pipeline with appropriate chunking and indexing
> Store knowledge in pieces the search can find, and never cut one mid-sentence.

**Check:** Is chunking strategy stated (size, overlap, structure-aware
splitting on headings/paragraphs/code blocks)? Does it respect semantic
boundaries for the actual corpus (tables, code, contracts)? Is the index
type matched to corpus size and update rate? Is there an update/re-index
strategy?
**Anchors:** 0-3 no stated strategy · 4-6 fixed-size chunks, corpus quirks
ignored · 7-8 structure-aware chunking + justified index · 9-10 + refresh
strategy + retrieval evals on real queries
**Red flags (auto-HIGH):** fixed-size chunking straight through
tables/code/legal clauses the use case depends on; no re-index path for a
corpus that changes
**Design:** chunking rule per content type; index choice + why; refresh
cadence.

## 3.4 Apply retrieval strategies matched to data shape and query pattern
> Match the search to the data you really have, and set a floor so a bad match returns nothing.

**Check:** Is the retrieval mode (semantic / keyword / hybrid / structured
query) matched to how users actually ask and how data is shaped? Is there a
similarity floor so low-confidence matches return "not found" instead of
noise? Is top-k justified?
**Anchors:** 0-3 default top-k semantic for everything · 4-6 mode fits, no
floor · 7-8 mode justified + relevance floor · 9-10 + fallback behavior
defined when nothing clears the floor
**Red flags (auto-HIGH):** no relevance threshold — the system always
answers from the best of a bad batch (hallucination feeder)
**Design:** retrieval mode + floor value + behavior when below floor (say
"I don't know", escalate, or ask).

## 3.5 Analyze authentication and authorization requirements
> Never let the AI tell you who it is. Check its badge at the door, every time.

**Check:** Is caller identity established OUTSIDE the model (session, token,
mTLS) — never from model output or prompt content? Is authorization enforced
per tool call at the tool boundary? Does the agent act with the USER's
privileges, not a god-mode service account?
**Anchors:** 0-3 identity from prompt/model, shared super-account · 4-6
authn outside model but coarse authz · 7-8 per-tool authz, user-scoped
privileges · 9-10 + audit log of every privileged call with acting identity
**Red flags (auto-HIGH):** model-asserted identity trusted anywhere; one
shared service account executing all users' actions; tool boundary trusts
the agent's claim of permission
**Design:** identity flow diagram: where the badge is checked; per-tool
authz matrix; audit trail.

## 3.6 Evaluate accuracy-latency trade-offs
> Fast or perfect — pick one, then be able to defend why.

**Check:** Is the accuracy/latency stance stated per user-facing operation
and tied to discovery answers? Are the levers named (model size, retrieval
depth, thinking budget, streaming)? Is the trade-off defended, not assumed
away?
**Anchors:** 0-3 "fast and perfect" assumed · 4-6 stance stated, levers
unnamed · 7-8 stance + levers + rationale · 9-10 + measured curve (what one
notch of each lever buys)
**Red flags (auto-HIGH):** stated SLA mathematically impossible with the
chosen stack (e.g. <2s p95 with multi-pass frontier reasoning + deep
retrieval)
**Design:** per operation: target latency, acceptable error, chosen lever
settings, and what gets sacrificed first under load.

## 3.7 Evaluate progressive discovery vs monolithic context strategy
> Carry everything with you, or fetch it when you need it. Size decides which.

**Check:** Is the carry-vs-fetch decision made from actual corpus size and
change rate? Small stable corpus → in-context (simpler); large or changing →
fetch on demand (RAG/tools). Is the decision revisitable as the corpus
grows?
**Anchors:** 0-3 mismatch, unexamined · 4-6 workable but unjustified ·
7-8 justified by size/change-rate numbers · 9-10 + growth threshold that
triggers migration
**Red flags (auto-HIGH):** entire large corpus stuffed into every request's
context (cost/latency explosion at stated volume)
**Design:** state corpus size + change rate; pick carry or fetch; write the
growth trigger into an ADR.

## 3.8 Analyze observability challenges at scale
> See what it is really doing out there, and never let the watching break the working.

**Check:** Are traces correlated end-to-end (request id across model calls,
tools, retrieval)? Is there sampling so observability cost/latency stays
bounded at stated volume? Are prompts/outputs logged with PII discipline?
**Anchors:** 0-3 print-debugging only · 4-6 logs exist, no correlation or
sampling plan · 7-8 correlated traces + sampling + PII policy · 9-10 +
dashboards/alerts tied to Domain 4 metrics
**Red flags (auto-HIGH):** full prompts with user PII logged to an
uncontrolled sink; synchronous logging in the request path that can take the
service down
**Design:** trace propagation plan; sampling rates; PII redaction rule;
observability overhead budget.
