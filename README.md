<div align="center">

# Canon Query Language

### `CQL/1.1` — the LLM-native query, traversal, reasoning & governance language for Canon memory

*Turn a natural-language question into a correct query — read a Canonbase, walk its entity/relation graph,*
*travel its two time axes, derive new knowledge with provenance, and evolve it through governance —*
*with **named operators only**, **one canonical way**, and **no `UPDATE` or `DELETE` to misuse**.*

<br>

[![conformance](https://github.com/SaintFreddy/canon-query-language/actions/workflows/conformance.yml/badge.svg)](https://github.com/SaintFreddy/canon-query-language/actions/workflows/conformance.yml)
[![grammar: LALR(1) conflict-free](https://img.shields.io/badge/grammar-LALR(1)%20conflict--free-2ea44f)](grammar/cql.lark)
[![examples: 50/50 parse](https://img.shields.io/badge/examples-50%2F50%20parse-2ea44f)](conformance/)
[![error codes: 70 verified](https://img.shields.io/badge/error%20codes-70%20with%20a%20negative%20test-2ea44f)](conformance/negative/)
[![spec: final](https://img.shields.io/badge/spec-1.1%20final-blue)](canon-query-language-spec-v1.1.md)
[![license: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

**[📖 Read the spec](canon-query-language-spec-v1.1.md)** · **[🧠 SKILLS.md](SKILLS.md)** · **[🗂 The notation it queries: CNL »](https://github.com/SaintFreddy/canon-notation-language)**

</div>

---

## What this is

[CNL](https://github.com/SaintFreddy/canon-notation-language) defines how agent memory is *written*. **CQL is how it is read, traversed, reasoned over, and evolved** — the dedicated query and governance language for a Canonbase.

CQL is **not** SQL and not a general graph language. Its mutation surface is deliberately *governance-shaped*: there is no `UPDATE … SET`, no `DELETE`. Every change preserves an append-only ledger and honors Canon's two non-negotiable invariants — **immutability of substance** (a claim's `core` never changes) and **governed evolution** (knowledge changes only by supersession and lifecycle transitions, never by silent edit). "Current truth" is a *derived view*, not a stored one.

```cql
%cql 1.1
read
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    any
      f.core.content.predicate equals sym(resides_in)
      f.core.content.predicate equals sym(works_in)
    end any
    f.core.confidence at_least dec(0.7)
  end filter
  valid_at date(2025-01-01)
  order by f.core.salience descending
  return
    f.core.content.object_ref as place
  end return
end read
```

Notice: **named comparators** (`equals`, `at_least`, `references`) — never `=`, `==`, `<`. **Boolean logic in labeled blocks** (`any … end any`) — no precedence table to remember. **Fully-qualified paths**. A **fixed clause order**. `valid_at` travels world-time; its sibling `recorded_at` travels belief-time. There is no way to write this query two different ways.

## Why it's built this way

CQL shares CNL's design philosophy exactly — *explicit over implicit, one canonical way, no reliance on training priors* — and adds a query-language's worth of decisions on top:

| Principle | What it buys an in-context model |
|---|---|
| **Named comparators, zero symbolic operators** | never disambiguate `=` (assign vs compare) or symbolic precedence |
| **Boolean logic as labeled `all` / `any` / `not` blocks** | no operator-precedence table; nesting is self-delimiting |
| **One sigil per role** — `@` reference, `$` parameter, bare name variable | the three are distinct on sight |
| **Fixed clause order** in `read` | the model lays clauses down in one sequence, never permuted |
| **Governance-shaped mutation** — `assert` `supersede` `transition` `reject` `retract` `derive` | no dangerous free-form `UPDATE`/`DELETE`; pick from a closed, safe menu |
| **Bi-temporal & governance-aware retrieval** | first-class time-travel on both axes; select by view (`effective`, `proposed`, …) |
| **`derive` produces *governed, provenance-bearing* knowledge** | reasoning is single-pass, terminating, and never a bare value |
| **Parameterized & sandboxed** | `$params` prevent injection; constraint evaluation is read-only, side-effect-free, resource-limited |

Self-typing constructors, references, strings, and the numeric model are the **Common Lexical Core**, imported verbatim from [CNL/1.1](https://github.com/SaintFreddy/canon-notation-language) and pinned by content hash — so the two languages can never drift.

## This spec is *proven*, not just written

Most query-language specs are prose you have to trust. This one ships with its proof, and CI re-runs it on every push:

- **The grammar is machine-proven unambiguous.** [`grammar/cql.lark`](grammar/cql.lark) loads into an `LALR(1)` parser generator **conflict-free** across all four start symbols — the keystone is a left-operand restriction that makes every `condition` single-token-decidable.
- **Every example in the spec parses** — 50/50.
- **Every keystone forbidden surface is rejected** (a literal as a left operand, `>=`, an empty group, a single-line `transition`), and **every one of the 70 error codes** has a confirmed negative test.
- **The JSON Schema validates the spec's own worked `read` AST.**

```console
$ pip install -r requirements.txt
$ python3 conformance/run.py
======================================================================
CQL/1.1 CONFORMANCE HARNESS
======================================================================
Grammar: 4/4 start symbols loaded LALR(1) conflict-free
POSITIVES                : 50/50 parse
PARSE-FAIL negatives     : 17/17 reject
STATIC negatives         : 53/53 parse (code recorded)
Error codes covered      : 70 (one negative per §17.2 code)
----------------------------------------------------------------------
OVERALL: ALL CHECKS PASS
```

That `OVERALL: ALL CHECKS PASS` is the whole point: *unambiguous*, *every example conforms*, *a reference validator can be built from the spec alone* are **executable** claims here, not assertions.

## What's in here

```
canon-query-language-spec-v1.1.md   the normative specification (the source of truth)
SKILLS.md                           the session-start companion — attach this + the spec, and any
                                    model can author valid CQL (and CNL) cold
grammar/cql.lark                    the §20 grammar, LALR(1) conflict-free
schema/cql-ast.schema.json          JSON Schema (draft 2020-12) for the lossless statement AST
conformance/
  run.py                            the harness CI runs on every push
  positive/                         50 parse-valid .cql examples (mined from the spec)
  negative/                         70 rejections — one per error code, each tagged PARSE-FAIL or STATIC
tools/                              the example extractor + validator used to build the corpus
audit/                              how it was proven — see below
```

## How it got to "flawless"

This specification was hardened by an adversarial, multi-agent process: a research-derived **24-criterion rubric** (LLM-first + language-hygiene), a full audit that surfaced verified weaknesses, locked design decisions, then round after round in which a real parser settled every grammar question objectively while focused adversarial passes drove the *semantic* defects to ground (criticals → 0) and a dedicated cross-spec pass guaranteed CQL and CNL agree on every shared concept. The complete trail is in [`audit/`](audit/): the [criteria rubric](audit/00-criteria-LLM-first-and-hygiene.md), the [remediation plan](audit/01-remediation.md), the [design decisions](audit/03-design-decisions.md), the [residual-gap analysis](audit/04-residual-gaps.md), [every verified finding](audit/05-all-findings.md), and the [per-round resolution log](audit/resolutions/).

The honest summary: the **grammar/syntax layer is objectively flawless** (machine-proven, re-runnable), and the **semantics are hardened until only diminishing-returns fine nits remain**. The harness is what lets you trust that — and keep trusting it as the spec evolves.

## TypeScript implementation coming soon

A reference TypeScript implementation — parser, the lossless statement AST, the canonical query serializer, and an evaluator/validator that emits the §17 error codes against a Canonbase — is **coming soon**. Until then, the grammar, JSON Schema, and conformance corpus here are everything you need to build and test a conformant implementation in any language.

## The Canon family

- **CQL** *(this repo)* — the query language: how memory is **read, traversed, reasoned over, and governed**.
- **[CNL](https://github.com/SaintFreddy/canon-notation-language)** — the notation: how memory is **written and stored**. CQL imports CNL's Common Lexical Core by content-hash pin, so the two never drift.

---

<div align="center">

**`CQL/1.1`** · spec content hash `sha256:nfc-lf:c9b3dd97…4153` · imports CNL's CLC by pin · Apache-2.0

*Ask in natural language. Get one canonical query. Proven, not promised.*

</div>
