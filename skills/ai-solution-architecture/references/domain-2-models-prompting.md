# Domain 2 — Models, Prompting & Context Engineering

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 2.1 Select appropriate foundation models based on trade-offs
> Use the cheapest brain that is good enough, and always keep a spare.

**Check:** Is each model choice named with a reason tied to the task's
difficulty, latency, and cost budget? Is there evidence a cheaper/smaller
model was considered (or tested)? Is a fallback model named with a switch
trigger (outage, quota, quality regression)?
**Anchors:** 0-3 one unnamed or default model, no reasoning · 4-6 model
named, no cheaper-option analysis or no fallback · 7-8 justified choice +
named fallback · 9-10 choice backed by eval data + fallback with tested
switch path
**Red flags (auto-HIGH):** hard dependency on a single provider with no
fallback for a production SLA system; frontier-priced model where the doc's
own eval bar is passable by a small model
**Design:** per task: chosen model + why + fallback + switch trigger; cite
eval evidence when claiming a smaller model isn't good enough.

## 2.2 Design system prompts, templates, and guardrails
> Write the job description properly, and refuse to start if a page is missing.

**Check:** Does the system prompt define role, constraints, output contract,
and refusal rules? Are prompts templated with validated slots (missing
required input → refuse, not improvise)? Is untrusted input kept out of the
instruction position?
**Anchors:** 0-3 ad-hoc prompt, user text mixed into instructions · 4-6
role defined, weak input validation · 7-8 templated + validated + refusal
rules · 9-10 + injection-aware separation of instructions from data
**Red flags (auto-HIGH):** user-controlled text concatenated into the system
prompt; prompt proceeds on missing required inputs by guessing
**Design:** system prompt = job description (role, constraints, contract,
refusals); template slots validated before assembly; data quoted/fenced,
never appended to instructions.

## 2.3 Apply prompt engineering techniques
> Teach it how to think about the task — and know when thinking slower buys you nothing.

**Check:** Is the technique (zero-shot / few-shot / chain-of-thought /
extended thinking) matched to task complexity? Are few-shot examples
representative of real inputs? Is expensive thinking justified by a measured
quality gain rather than habit?
**Anchors:** 0-3 technique-by-habit, no matching · 4-6 reasonable but
unmeasured · 7-8 matched with rationale · 9-10 matched + measured (eval
shows the technique earns its latency/cost)
**Red flags (auto-HIGH):** chain-of-thought or extended thinking on a
high-volume trivial task, blowing the stated latency or cost budget
**Design:** state technique per task with one-line rationale; plan the eval
that proves the expensive technique pays.

## 2.4 Optimize context windows and manage token usage
> The AI's memory has a wall. Stuff it full and the whole thing goes silent.

**Check:** Is there a context budget per request (what goes in, max sizes)?
Is there an overflow strategy (truncate oldest / summarize / fetch on
demand)? Is long-conversation growth bounded?
**Anchors:** 0-3 unbounded stuffing, no budget · 4-6 informal limits ·
7-8 explicit budget + overflow strategy · 9-10 + token telemetry per request
in production
**Red flags (auto-HIGH):** unbounded conversation history or retrieval dump
that will exceed the window at realistic volume; context overflow handled by
silent truncation of instructions
**Design:** context budget table (component → max tokens); overflow rule;
what is NEVER truncated (system prompt, safety rules).

## 2.5 Implement prompt reuse strategies
> If you send the same thing twice, you should only pay for it once.

**Check:** Is the static prompt prefix ordered for cache hits (stable
content first, variable content last)? Are shared prompt modules reused
across features (skills/templates) rather than copy-pasted? Is caching
actually available on the chosen provider/deployment?
**Anchors:** 0-3 no reuse thought, dynamic content at top · 4-6 some
modularity, cache-hostile ordering · 7-8 cache-friendly ordering + shared
modules · 9-10 + measured cache hit rate target
**Red flags (auto-HIGH):** timestamp/user-id/random content injected at the
TOP of a high-volume prompt, defeating caching and multiplying cost at scale
**Design:** prompt layout: [stable system + tools + knowledge] → [session
context] → [request]; name what is cached and the expected hit rate.
