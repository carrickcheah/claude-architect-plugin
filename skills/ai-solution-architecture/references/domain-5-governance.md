# Domain 5 — Governance, Safety & Risk Management

Reviewer: grade only this domain. Score 0-10 using the anchors; justify in
prose. Red-flag matches are HIGH findings.

## 5.1 Implement guardrails and safety controls
> Some things it must never do. Lock them twice, and do not hand it the key.

**Check:** Are guardrails layered — input filtering, output filtering, AND
tool-level restrictions — so no single bypass defeats them? Are hard denies
enforced OUTSIDE the model (code/config), not only by prompt instruction?
Is the never-do list written down?
**Anchors:** 0-3 prompt-only "please don't" safety · 4-6 one enforcement
layer · 7-8 two+ layers incl. non-prompt enforcement · 9-10 + tested bypass
attempts (red-team cases in the eval set)
**Red flags (auto-HIGH):** any must-never-do behavior enforced ONLY by
system-prompt instruction; the model holds credentials/keys for actions it
must never take
**Design:** never-do list; enforcement map: rule → layer(s) → mechanism;
keys kept outside the model's reach.

## 5.2 Identify risks, limitations, and failure modes
> Know how it will break before it breaks, and write it down while you are calm.

**Check:** Is there a written failure-mode analysis (hallucination, prompt
injection, data leakage, provider outage, drift, abuse) with likelihood,
impact, detection, and mitigation per mode?
**Anchors:** 0-3 none · 4-6 partial list, no mitigations · 7-8 full table
with detection + mitigation · 9-10 + mitigations tested (chaos/red-team) and
reviewed on a cadence
**Red flags (auto-HIGH):** no failure-mode analysis at all for a
production-bound system; injection unconsidered for a system reading
untrusted content
**Design:** failure-mode table: mode → likelihood → impact → detection →
mitigation → owner.

## 5.3 Apply human-in-the-loop validation strategies
> Know when to stop and call a human — and make stopping something it cannot undo.

**Check:** Are the actions requiring human approval listed (irreversible,
high-value, legally significant)? Is the gate TECHNICAL (workflow stops;
model lacks the tool/permission to proceed), not a prompt convention? Can
escalation be triggered by uncertainty, not only by rules?
**Anchors:** 0-3 no HITL where stakes demand it · 4-6 HITL listed but
prompt-enforced · 7-8 technical gate on listed actions · 9-10 + uncertainty
routing + audit of overrides
**Red flags (auto-HIGH):** the model can execute an irreversible/high-stakes
action (payment, deletion, legal commitment) without a human gate; the gate
is undoable by the model itself
**Design:** gated-action list; gate mechanism (missing tool/permission, not
missing instruction); escalation criteria incl. "not sure".

## 5.4 Ensure compliance with regulations
> Follow the law for sensitive data, and never fly a flag you cannot back.

**Check:** Are applicable regimes identified for the actual data and users
(PDPA for Malaysian personal data, GDPR where EU users, sector rules for
health/finance)? Are residency, retention, deletion, and consent addressed?
Are capability claims (accuracy, "compliant", certifications) backed?
**Anchors:** 0-3 regulated data, zero compliance mapping · 4-6 regimes named,
obligations unmapped · 7-8 obligations mapped to mechanisms · 9-10 + deletion
/subject-access paths designed and testable
**Red flags (auto-HIGH):** PII/health/financial data flowing to third-party
model APIs with no basis, residency, or retention answer; unbackable
compliance claims in user-facing copy
**Design:** data map (what, where, whose) → regime → obligation → mechanism;
retention/deletion path.

## 5.5 Address ethical AI considerations
> Be fair, and be honest that it is a bot.

**Check:** Do users know they are talking to AI (disclosure at first
contact)? For decisions affecting people (pricing, eligibility, moderation):
is bias evaluated across relevant groups? Is there a stated path to contest
/reach a human?
**Anchors:** 0-3 presents as human / no fairness thought where it matters ·
4-6 disclosure only · 7-8 disclosure + bias eval where applicable + contest
path · 9-10 + fairness metrics in the standing eval set
**Red flags (auto-HIGH):** system deliberately presents as human to
customers; demographic-sensitive decisions with no bias evaluation
**Design:** disclosure copy + placement; fairness eval plan when decisions
touch people; contest/human path.
