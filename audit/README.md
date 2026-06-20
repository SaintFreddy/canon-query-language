# How CQL/1.1 was proven — the audit trail

This folder is the record of the adversarial hardening that took CQL from a draft to a
machine-verified specification. It exists so a third party can see *not just* the final
spec, but every weakness that was found and exactly how each was resolved.

| File | What it is |
|---|---|
| [`00-criteria-LLM-first-and-hygiene.md`](00-criteria-LLM-first-and-hygiene.md) | The 24-criterion gold-standard rubric (14 LLM-first + 10 language-hygiene) every line of syntax was judged against. Built first, web-grounded (Magpie philosophy, LLM generation failure modes, PL hygiene, prior-art). |
| [`01-remediation.md`](01-remediation.md) | The consolidated, prioritized remediation plan for CQL — every verified weakness turned into a concrete change. |
| [`03-design-decisions.md`](03-design-decisions.md) | The cross-cutting design decisions (single canonical encoding, the relaxation collapse, conformance naming, the SKILLS.md companion). |
| [`04-residual-gaps.md`](04-residual-gaps.md) | The "second wave" — deeper gaps a 2-years-later assessor would still flag, surfaced by a completeness critic and then closed. |
| [`05-all-findings.md`](05-all-findings.md) | Every verified finding from the first full audit, with its adversarial verdict. |
| [`DECISIONS.md`](DECISIONS.md) | The four locked product decisions that governed the whole hardening. |
| [`resolutions/`](resolutions/) | The per-round resolution log — the exact fix pinned for every finding in every fix→re-audit cycle. |

## The method

The decisive technique was **mechanical verification**. An adversarial-LLM audit of a ~4,000-line
spec *plateaus* — there is always one more fine inconsistency a hostile reader can manufacture. But a
**real parser** settles the entire "does it parse / is it ambiguous" class as ground truth: the
[grammar](../grammar/) loads `LALR(1)` conflict-free and every example parses. A focused adversarial
**semantic** audit then drove the *meaning* defects to zero criticals. Both halves are re-runnable:
`python3 ../conformance/run.py`.

Coverage: every one of the **70 error codes** in the §17.2 catalog has a confirmed negative test.
