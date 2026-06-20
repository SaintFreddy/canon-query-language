# Canon DSL Skill — Operational companion for CNL/1.1 + CQL/1.1

> NON-NORMATIVE. Session-start operational layer. Read this with the two
> normative specs attached. This file teaches you to *emit* valid Canon
> Notation Language (CNL) records and Canon Query Language (CQL) statements;
> it is not the language definition.

---

## 0. Governance preamble (read first, binding on this file)

This document is a cheat-sheet over two authoritative specifications. It has
**zero normative force**. The six clauses below govern how to treat it.

```
pins:
  cnl: 1.1 sha256:nfc-lf:2418e23d61ac0e81e85805d4a9f2eaacde1349f5a5658d883039def50d33a76f
  cql: 1.1 sha256:nfc-lf:c9b3dd97aac70031307becc07e2d7a54050c657b0919017ec7a0e8934f014153
  clc: sha256:nfc-lf:2418e23d61ac0e81e85805d4a9f2eaacde1349f5a5658d883039def50d33a76f
```

1. **PRECEDENCE.** On ANY conflict between this SKILLS.md and CNL/1.1 or
   CQL/1.1, **the spec wins, unconditionally.** This file cites the specs; it
   never overrides them. Any RFC-2119 keyword here is a quotation of the spec,
   not an independent requirement. This preamble is itself subject to this
   clause: if it ever contradicts the spec, it loses.

2. **VERSION PIN (dual, by digest).** The `pins:` block binds this file to
   BOTH specs and to the Common Lexical Core (CLC) by content hash
   (`sha256:nfc-lf:<hex>`, the CQL §3.1 form). A loader MUST verify the
   in-context spec artifacts match these digests; a mismatch means this file
   is stale and MUST be ignored in favour of the specs. **Lockstep rule:** any
   CLC change is a coordinated MAJOR re-issue of CNL + CQL + SKILLS together.

3. **NO CONSTRUCT BEYOND THE SPEC.** Every keyword, constructor, comparator,
   function, view, state, method, kind, error code, and skeleton slot here
   exists in the normative spec at the pinned version. This file introduces
   **nothing** new. If you find a token here that is not in the spec, the spec
   is authoritative and the token is an error in this file.

4. **NO ALTERNATIVE SURFACE FORM.** This file shows exactly **one** way to
   write each construct: the canonical surface. No shorthand, no abbreviation,
   no "compact"/"v2" form, no inline-vs-block alternative, no optional-token
   variant. The language admits one canonical form per situation (zero
   relaxations); every other shape is labelled a NEGATIVE example here.

5. **EXAMPLE PROVENANCE.** Every positive example parses under the shipped
   CNL/1.1 and CQL/1.1 grammars. Every negative example either fails to parse
   or is a documented **static-rule** rejection (a semantic check, not a
   grammar error) — the kind is named beside each one. A positive example that
   did not parse would teach a bug; there are none.

6. **SCOPE FENCE.** This is the OPERATIONAL layer (skeletons, few-shots,
   lookup lists, decision tables, traps, self-check). It does **not** restate
   the full normative semantics, the complete EBNF, the canonicalization
   algorithm, or the complete error catalogue — those live in the spec and are
   cited by section. Where a rule is summarized here, the **citation is the
   authority**. Human readability is not a goal of this file; machine-faithful
   imitation is.

**Document map.** Part S (shared core) → Part C (CNL authoring) → Part Q (CQL
authoring). Read Part S first: its rules apply to both languages.

---
---

# PART S — Shared core (the Common Lexical Core)

The CLC is one artifact, defined in CNL/1.1 §4 / §13.4 and consumed verbatim
by CQL (CQL §3.0). Constructors, strings, references, `none`, lists, maps, and
the `sym` vocabulary are **identical** in both languages. Learn them once here.

## S1. Self-typing constructors — the ONLY non-string scalar form

Every non-string scalar value carries a mandatory prefix constructor that fixes
its type at the literal site (CNL §4.2.1, DEC-2). There are **seven**:

| Constructor | Writes a… | Canonical example |
|---|---|---|
| `int(…)`   | integer (ℤ, unbounded)            | `int(42)`  `int(-7)`  `int(0)` |
| `dec(…)`   | decimal (arbitrary-precision)     | `dec(0.96)`  `dec(1.0)`  `dec(-0.5)` |
| `bool(…)`  | boolean                           | `bool(true)`  `bool(false)` |
| `date(…)`  | calendar date                     | `date(2026-06-19)` |
| `ts(…)`    | UTC timestamp (RFC 3339, `Z`)     | `ts(2026-06-19T09:00:00Z)` |
| `dur(…)`   | ISO-8601 duration                 | `dur(P1Y2M)`  `dur(PT30M)` |
| `sym(…)`   | controlled symbol `[a-z][a-z0-9_]*` | `sym(resides_in)`  `sym(canonical)` |

Three value forms are **not** constructors and stay bare:

- **Strings** stay double-quoted: `"Freddy resides in Dubai."`
- **References** stay `@ns:id`: `@entity:freddy` (see S4).
- **`none`** stays a bare keyword (and, in CQL only, `now` / `today`).

**The constructor-argument guard (CNL §4.2.1, M-G2/M-G3).** The argument is
**ONE bare canonical literal token** — nothing else:

- no quotes — `int("5")` is rejected;
- no arithmetic — `int(2024+1)` is rejected;
- no nesting — `int(int(5))` is rejected;
- no radix, no digit separator, no exponent — `int(1_000)`, `dec(1e3)` rejected;
- no leading zeros — `int(007)` rejected; no missing parts — `dec(.5)`, `dec(1)` rejected;
- exactly one canonical spelling per value (see S3 for `dec` spelling).

Positive (each parses):
```
int(42)   dec(0.96)   bool(true)   date(2026-06-19)
ts(2026-06-19T09:00:00Z)   dur(P1Y2M)   sym(resides_in)
"Freddy resides in Dubai."   @entity:freddy   none
```

Negative (paired with the triggering code — see S6 / Part-C §C7):
```
int("5")      → CNL-LITERAL-NONLITERAL-ARG   (parse-fail: quoted arg)
int(2024+1)   → CNL-LITERAL-NONLITERAL-ARG   (parse-fail: arithmetic)
int(007)      → CNL-LEX-NUM-NONCANONICAL     (parse-fail: leading zero)
dec(1)        → CNL-LEX-NUM-NONCANONICAL     (parse-fail: no fraction digit)
dec(.5)       → CNL-LEX-NUM-NONCANONICAL     (parse-fail: no integer part)
dec(0.10)     → CNL-LITERAL-NONCANONICAL     (STATIC: trailing zero; use dec(0.1))
dec(1.50)     → CNL-LITERAL-NONCANONICAL     (STATIC: trailing zero; use dec(1.5))
```

## S2. The value-vs-schema fence — the parenthesis is the discriminator

CNL has two positions where a type keyword can appear. They are told apart by
**one token of lookahead** (CNL §15.4, DEC-2):

- A type keyword **immediately followed by `(`** is a **value-position scalar
  constructor**: `int(180)`, `sym(active)`.
- A type keyword **without `(`** (optionally continued by a positional sub-key
  `to:`/`of:`/`key:`/`value:`/`values:`) is a **schema-position type
  expression** — used only inside a Composition `define kind` field.

Parenthesis-free schema type-expression forms (CNL §15.3, §4.2.2):

| Intent | Schema form |
|---|---|
| a scalar field        | `type: string` · `type: int` · `type: dec` · `type: bool` · `type: date` · `type: ts` · `type: dur` · `type: sym` · `type: any` |
| an enumeration        | `type: enum values: [ sym(a), sym(b) ]` |
| a reference to a kind | `type: ref to: entity` |
| a list                | `type: list of: ref to: task` |
| a map                 | `type: map key: sym value: dec` |

```
# VALUE position (inside a record core):
height_cm: int(180)

# SCHEMA position (inside a Composition define kind):
field watchers
  required: bool(true)
  type: list of: ref to: entity
end field
```

Negatives:
```
height_cm: int            → CNL-SCHEMA-TYPEEXPR-FORM / parse-fail (bare type kw in value position)
type: enum(active, done)  → parse-fail (call-form deleted; use enum values: [ sym(active), sym(done) ])
type: ref(task)           → parse-fail (call-form deleted; use ref to: task)
```
The call forms `enum()`/`ref()`/`list()`/`map()` do **not** exist.

## S3. The numeric model — int ≠ dec, two equalities, tagged-string JSON

- `int` is the unbounded integers ℤ. `dec` is arbitrary-precision base-10.
- **Canonical `dec` spelling:** exactly one `.`, at least one fraction digit,
  no trailing zero beyond a single `0`. So `dec(1.0)`, `dec(0.1)`, `dec(10.0)`,
  `dec(1.5)` are canonical; `dec(1)`, `dec(1.)`, `dec(0.10)`, `dec(1.50)` are not.
- Bounded fields `confidence` / `salience` / `strength` live in
  `[dec(0.0), dec(1.0)]` and are always written with `dec(…)`.
- **Two distinct relations** (CNL §4.2.3):
  - **data-equality** — `int(1)` ≠ `dec(1.0)` (distinct types). This is what
    seal / dedup / identity use. Never collapse them when sealing.
  - **comparison-equality** — `int(1)` ≡ `dec(1.0)`. This is what CQL
    `at_least` / `less_than` / `min` / `max` use.
- **JSON projection** (CNL §14.1): `int`/`dec` project to **tagged JSON
  strings** `"int:42"` / `"dec:0.96"`, **never** bare JSON numbers. `sym`
  projects to `"sym:s"`; a reference to `"@ns:id"`; `bool` to `true`/`false`;
  `none` to `null` (only for an explicit `none`). A genuine string that would
  collide with a tag is escaped `"str:…"` (e.g. the string `"dec:0.96"` →
  `"str:dec:0.96"`), so reverse projection stays unambiguous.

## S4. References and the URN rule

| Form | Shape | Use |
|---|---|---|
| intra-base   | `@ns:id`        | `@entity:freddy`, `@fact:dubai-residence` |
| cross-base   | `@base::ns:id`  | `@other-base::entity:x` |
| composition  | `@composition:id/M.N` | `@composition:planning/0.2` |

`urn:canon:…` is **transport-only** and MUST NOT appear in a record body
(`CNL-REFERENCE-URN-IN-BODY`). A namespace is `[a-z][a-z0-9_]*`; a local-id is
`[A-Za-z0-9][A-Za-z0-9_.-]*` (no `/`).

## S5. The language fence — CNL-only vs CQL-only vs shared

The single risk of a combined skill is bleeding a CQL-only construct into CNL
data, or vice versa. Hold this fence:

| SHARED (CLC — both languages) | CNL-only (`.canon`) | CQL-only (`.cql`) |
|---|---|---|
| `int/dec/bool/date/ts/dur/sym` constructors | `canonbase` / `composition` / `fragment` | `read/assert/supersede/transition/reject/retract/derive/validate` |
| strings `"…"`, references `@ns:id` | `canon … end canon`, `core` / `status` | `match`/`filter`/`view`/`return`/`group by` |
| `none` bareword | `content` / `temporal` / `provenance` | `$param` parameters |
| lists `[ … ]`, maps `{ … }` | `lifecycle` / `transition` blocks | named comparators (`equals`, `at_least`, …) |
| the `sym(…)` vocabulary | `define kind` / `define relation` | `valid_at` / `recorded_at`, `into`, barewords `now` / `today` |

A `$param`, a named comparator, or `now`/`today` MUST NOT appear inside a
`.canon` record. A `canonbase`/`core`/`status` block MUST NOT appear inside a
`.cql` statement. (Two seams legitimately cross: a CNL Composition `check:`
value holds a CQL condition-seq, and a CQL `derive`'s body is stored verbatim
as CNL `provenance.derivation.query` — see §C7 and §Q11.)

## S6. Flat closed-vocabulary lookup lists

Each list is **CLOSED**: reject any token not in the set. Cited to the spec.

- **CNL base kinds** (CNL §9): `entity` · `relation` · `fact` · `preference` ·
  `episode` · `procedure` · `note`. Written as `kind: sym(fact)`.
- **Governance states** (CNL §12.1, closed, **seven**): `submitted` ·
  `waiting_room` · `proposed` · `canonical` · `rejected` · `retracted` ·
  `superseded`. Reviewing states = `{submitted, waiting_room, proposed}`.
- **Provenance methods** (CNL §11.3): `asserted` · `extracted` · `derived` ·
  `imported` · `observed`. Written as `method: sym(extracted)`.
- **Actor key** (CNL §11.2): `by` — the ONE actor key everywhere. `agent` was
  deleted.
- **Constructors** (S1): `int` · `dec` · `bool` · `date` · `ts` · `dur` · `sym`.
- **Type-expr heads** (schema): `string` · `int` · `dec` · `bool` · `date` ·
  `ts` · `dur` · `sym` · `any` · `enum` · `ref` · `list` · `map`.
- **CQL statements** (CQL §5.1): `read` · `assert` · `supersede` ·
  `transition` · `reject` · `retract` · `derive` · `validate`.
- **CQL views** (CQL §6.4): `effective` · `canonical` · `proposed` ·
  `waiting_room` · `submitted` · `pending` · `rejected` · `retracted` ·
  `superseded` · `all`.
- **CQL comparators** (CQL §7.2, closed): `equals` · `not_equals` ·
  `greater_than` · `at_least` · `less_than` · `at_most` · `contains` ·
  `not_contains` · `starts_with` · `ends_with` · `matches` · `references` ·
  `in` · `not_in` · `exists` · `is_none` · `is_not_none`.
  **DELETED — never use:** `between` (use `at_least` + `at_most`), `is_one_of`
  (use `in`). No symbolic operators (`=`, `<`, `>`, `&&`, `!`).
- **CQL functions** (CQL §7.4, closed): `count` · `count_distinct` · `sum` ·
  `avg` · `min` · `max` · `any_true` · `all_true` · `collect` · `year` ·
  `month` · `day` · `date_of` · `age` · `duration_between` · `lower` · `upper`
  · `length` · `concat` · `substring` · `resolve` · `exists_path` · `degree` ·
  `round` · `abs`.
- **CQL traversal directions** (CQL §8.3): `outgoing` · `incoming` · `either`.
- **CQL return shapes** (CQL §8.6): `as canon` · `as json` · `as yaml`; or an
  item list `<operand> as <name>`. The `distinct` modifier precedes the shape.
- **CQL order directions** (CQL §8.5): `ascending` · `descending`.
- **CQL barewords** (CQL §5.6): `none` · `now` · `today` (no parentheses).

## S7. The round-trip self-check protocol (both languages)

Before emitting, run this ritual. It catches the residual failure modes
(literal mis-typing, look-alike strings, non-canonical layout).

1. **Parse your text → canonical JSON** (CNL §13.4 / CQL §16.2). Assert:
   `int`/`dec` are **tagged strings** (`"dec:0.96"`, not `0.96`); `sym` is
   `"sym:…"`; `none` → `null`; references are `"@ns:id"`; object keys are in
   NFC code-point order; **no bare JSON numbers**.
2. **Render the canonical text form** (CCTF, CNL §13.5 / CQL §16.4): two-space
   indent per level; one member per line; members of a block in **ascending
   NFC code-point order** of key/head-keyword; one space after each `:`; every
   block closed by a **labelled** `end`; a `canon` closer echoes its id; **no
   trailing comma**.
3. **Compare:** `parse(print(x)) ≡ parse(x)` and `print(print(x))` is
   byte-identical. If your emitted text ≠ its CCTF, **replace it with the
   CCTF**.
4. **A surviving JSON diff localizes the bug** — most often a string that
   should be a `sym(…)`, a missing constructor, or an out-of-order map key. Fix
   the *value typing*, not the layout. Seal/dedup is over canonical JSON;
   text-equality is over CCTF; the two are independent (re-laying-out a record
   does not change its seal).

---
---

# PART C — CNL authoring (`.canon`)

## C1. Orientation — the shape of a record

A `canon` record is a `core` (immutable claim) + a `status` (mutable
governance), closed by `end canon @ns:id`. `state` is **always required** in
`status`. Every non-string scalar is a constructor; the actor key is `by`;
every block closes with a labelled `end`.

## C2. The fixed document skeletons (emit these every time)

Confine all variance to the body; keep the frame fixed (member order shown is
the CCTF order — ascending NFC code-point order within each block).

**(a) Minimal canon record** (smallest valid record):
```canon
canon @preference:pushback
  core
    assertion: "Freddy prefers direct pushback over agreement."
    confidence: dec(0.9)
    content
      polarity: sym(loves)
      scope: "in technical discussion"
      subject_ref: @entity:freddy
      toward_text: "direct critical pushback"
    end content
    kind: sym(preference)
  end core
  status
    state: sym(canonical)
  end status
end canon @preference:pushback
```

**(b) Full strict canon record** (core with content / confidence / temporal /
provenance; status with state + lifecycle + supersedes):
```canon
canon @fact:dubai-residence
  core
    assertion: "Freddy resides in Dubai, JLT Cluster V."
    confidence: dec(0.96)
    content
      object_ref: @entity:dubai-jlt-v
      predicate: sym(resides_in)
      subject_ref: @entity:freddy
    end content
    kind: sym(fact)
    provenance
      at: ts(2026-05-01T09:02:11Z)
      by: @agent:claude-opus-4-8
      method: sym(extracted)
      sources: [ @trace:session-882 ]
    end provenance
    salience: dec(0.7)
    temporal
      valid_from: date(2024-01-01)
      valid_to: none
    end temporal
  end core
  status
    lifecycle
      transition
        at: ts(2026-05-01T09:05:00Z)
        by: @agent:curator
        to: sym(proposed)
      end transition
      transition
        at: ts(2026-05-02T10:00:00Z)
        by: @agent:freddy
        reason: "Verified against onboarding form."
        to: sym(canonical)
      end transition
    end lifecycle
    state: sym(canonical)
  end status
end canon @fact:dubai-residence
```

**(c) Canonbase wrapper** (the complete-document frame: pragma → `canonbase`
→ sorted-key `meta` → optional `imports` → records → `end canonbase`):
```canon
%canon 1.1
canonbase @base:freddy-memory
  meta
    conformance: sym(strict)
  end meta
  canon @fact:fav-color
    core
      assertion: "Freddy's favorite color is teal."
      kind: sym(fact)
    end core
    status
      state: sym(canonical)
    end status
  end canon @fact:fav-color
end canonbase
```

**(d) Composition** (`define kind` with parenthesis-free type-exprs and an
opaque CQL `check:`):
```canon
define kind plan
  constraints
    rule must_have_tasks
      check: "count(self.content.tasks) at_least int(1)"
      message: "A plan must reference at least one task."
      severity: sym(error)
    end rule
  end constraints
  content
    field goal
      required: bool(true)
      type: string
    end field
    field owner
      required: bool(false)
      type: ref to: entity
    end field
    field plan_status
      required: bool(true)
      type: enum values: [ sym(draft), sym(active), sym(done), sym(abandoned) ]
    end field
    field tasks
      min_length: int(1)
      required: bool(true)
      type: list of: ref to: task
    end field
  end content
  doc: "A plan composed of ordered tasks."
  extends: none
end kind
```

Note: `state` is mandatory; there is no `default_state`. `by` is the actor
key. Every closer is labelled and a `canon` closer echoes its id.

## C3. Positive few-shot bank — every CNL construct once

**entity** (content split: name / aliases / attributes-map / entity_type):
```canon
canon @entity:freddy
  core
    assertion: "Freddy (Frederick Saint Maximum) is the founder building INFRA."
    confidence: dec(1.0)
    content
      aliases: [ "Frederick Saint Maximum" ]
      attributes: { city: "Dubai", project: "INFRA", role: "founder" }
      entity_type: sym(person)
      name: "Freddy"
    end content
    kind: sym(entity)
  end core
  status
    state: sym(canonical)
  end status
end canon @entity:freddy
```

**relation** (directed from/to + `type`):
```canon
canon @relation:freddy-builds-infra
  core
    assertion: "Freddy works on INFRA."
    confidence: dec(1.0)
    content
      directed: bool(true)
      from: @entity:freddy
      to: @entity:infra
      type: sym(works_on)
    end content
    kind: sym(relation)
  end core
  status
    state: sym(canonical)
  end status
end canon @relation:freddy-builds-infra
```

**fact** (subject/predicate/object split; qualifiers map):
```canon
canon @fact:dubai-residence-since-2024
  core
    assertion: "Freddy resides in Dubai, JLT Cluster V."
    confidence: dec(0.96)
    content
      object_ref: @entity:dubai-jlt-v
      predicate: sym(resides_in)
      qualifiers: { since: int(2024) }
      subject_ref: @entity:freddy
    end content
    kind: sym(fact)
  end core
  status
    state: sym(canonical)
  end status
end canon @fact:dubai-residence-since-2024
```

**preference** (polarity + scope + toward_text):
```canon
canon @preference:pushback
  core
    assertion: "Freddy prefers direct pushback over agreement."
    confidence: dec(0.9)
    content
      polarity: sym(loves)
      scope: "in technical discussion"
      subject_ref: @entity:freddy
      toward_text: "direct critical pushback"
    end content
    kind: sym(preference)
  end core
  status
    state: sym(canonical)
  end status
end canon @preference:pushback
```

**episode** (occurred_at ts + participants list + summary):
```canon
canon @episode:onboarding-call
  core
    assertion: "Freddy completed the onboarding call on 2026-05-01."
    confidence: dec(1.0)
    content
      location_text: "video call"
      occurred_at: ts(2026-05-01T09:00:00Z)
      outcome: "Onboarding form verified."
      participants: [ @entity:curator, @entity:freddy ]
      summary: "Initial onboarding and verification call."
    end content
    kind: sym(episode)
  end core
  status
    state: sym(canonical)
  end status
end canon @episode:onboarding-call
```

**procedure** (goal + `steps` / `step` blocks with order):
```canon
canon @procedure:export-canon
  core
    assertion: "How to export a Canonbase to JSON."
    confidence: dec(1.0)
    content
      goal: "Produce a lossless JSON copy of a Canonbase."
      steps
        step
          action: "Load the .canon file and validate against bound compositions."
          optional: bool(false)
          order: int(1)
        end step
        step
          action: "Serialize each record using the canonical JSON mapping."
          expects: "One JSON object per record, in canonical order."
          optional: bool(false)
          order: int(2)
          using: [ @tool:cnl-cli ]
        end step
      end steps
    end content
    kind: sym(procedure)
  end core
  status
    state: sym(canonical)
  end status
end canon @procedure:export-canon
```

**note** (free-text text + topic):
```canon
canon @note:context-window
  core
    assertion: "Loading large Canonbases into a finite context window motivates the JSON projection."
    confidence: dec(1.0)
    content
      text: "Density, where required, is obtained by compressing the canonical JSON, never by a second authored surface."
      topic: "encoding rationale"
    end content
    kind: sym(note)
  end core
  status
    state: sym(canonical)
  end status
end canon @note:context-window
```

**provenance — `derived` method with a `derivation` sub-block** (note the
embedded `query` is opaque inert data, CNL §11.5):
```canon
provenance
  at: ts(2026-06-06T11:00:00Z)
  by: @agent:reasoner
  derivation
    from: [ @fact:born-in-uk, @fact:uk-capital-london ]
    query: "derive fact where subject equals @entity:freddy"
    rule: "Transitive residence: subject resides where their established residence's locale resides."
  end derivation
  method: sym(derived)
  rationale: "Subject born in the UK; the UK's capital is London."
end provenance
```

**lifecycle with two transitions** (children ordered by `at:` ascending):
```canon
status
  lifecycle
    transition
      at: ts(2026-05-01T09:05:00Z)
      by: @agent:curator
      to: sym(proposed)
    end transition
    transition
      at: ts(2026-05-02T10:00:00Z)
      by: @agent:freddy
      reason: "Verified against onboarding form."
      to: sym(canonical)
    end transition
  end lifecycle
  state: sym(canonical)
end status
```

**supersession** (the superseding record carries `supersedes` as a list in its
`status`; the *predecessor*'s status is marked `superseded`):
```canon
canon @fact:residence-marina
  core
    assertion: "Freddy resides in Dubai Marina."
    content
      object_ref: @entity:dubai-marina
      predicate: sym(resides_in)
      subject_ref: @entity:freddy
    end content
    kind: sym(fact)
    provenance
      at: ts(2026-06-06T12:00:00Z)
      by: @agent:freddy
      method: sym(asserted)
    end provenance
  end core
  status
    state: sym(canonical)
    supersedes: [ @fact:dubai-residence ]
  end status
end canon @fact:residence-marina
```

**retraction transition** (a terminal transition carries a `cause:` marker —
`sym(erroneous)` for retract, `sym(not_accepted)` for reject; a bare terminal
transition without `cause:` is forbidden):
```canon
status
  lifecycle
    transition
      at: ts(2026-05-02T10:00:00Z)
      by: @agent:freddy
      to: sym(canonical)
    end transition
    transition
      at: ts(2026-06-10T14:30:00Z)
      by: @agent:curator
      cause: sym(erroneous)
      reason: "Onboarding form was misread; subject never resided here."
      to: sym(retracted)
    end transition
  end lifecycle
  state: sym(retracted)
end status
```

**imports block** (use targets, one per line):
```canon
imports
  use @composition:ai-memory-core/1.0
  use @composition:planning/0.2
end imports
```

**inline map / list / empty collections** (map keys are bare symbols in
ascending NFC order; values are self-typed):
```canon
content
  attributes: { city: "Dubai", verified: bool(true) }
  labels: [ sym(person), sym(founder) ]
  notes: { }
  prior: [ ]
end content
```

## C4. CNL negative bank — each paired with its exact error code

Format: `WRONG → CODE (parse-fail | STATIC) FIX`. "parse-fail" = rejected by
the grammar; "STATIC" = parses but fails a §16 static check.

```
confidence: 0.96
  → CNL-LEX-BARE-SCALAR        (parse-fail)   FIX: confidence: dec(0.96)

valid_from: 2026-06-19
  → CNL-LEX-BARE-SCALAR        (parse-fail)   FIX: valid_from: date(2026-06-19)

active: true
  → CNL-LEX-BARE-SCALAR        (parse-fail)   FIX: active: bool(true)

dec(0.10)
  → CNL-LITERAL-NONCANONICAL   (STATIC)       FIX: dec(0.1)   (no trailing zero)

int("5")
  → CNL-LITERAL-NONLITERAL-ARG (parse-fail)   FIX: int(5)     (bare literal, no quotes)

height_cm: int
  → CNL-SCHEMA-TYPEEXPR-FORM   (parse-fail)   FIX: height_cm: int(180)   (value needs a constructor)

end                                            (bare, in place of `end core`)
  → CNL-SYNTAX-UNLABELED-END   (parse-fail)   FIX: end core   (every end is labelled)

end canon                                      (no id echo)
  → CNL-SYNTAX-UNLABELED-END   (parse-fail)   FIX: end canon @fact:x

end content                                    (closing a core block)
  → CNL-SYNTAX-END-MISMATCH    (parse-fail)   FIX: match the opener (end core)

tags: [ sym(a), ]
  → CNL-SYNTAX-TRAILING-COMMA  (parse-fail)   FIX: tags: [ sym(a) ]

content { predicate: sym(p) }
  → CNL-SYNTAX-BLOCK-AS-MAP    (parse-fail)   FIX: content … end content   (braces are inline-map VALUES only)

m: { "a": int(1) }
  → CNL-LEX-MAP-KEY-FORM       (parse-fail)   FIX: m: { a: int(1) }   (map keys are bare symbols)

m: { b: int(2), a: int(1) }
  → CNL-SYNTAX-MAP-KEY-ORDER   (STATIC)       FIX: m: { a: int(1), b: int(2) }   (ascending NFC order)

m: { a: int(1), a: int(2) }
  → CNL-DUPLICATE-MAP-KEY      (STATIC)       FIX: unique keys only

# (record with a status block but no state field)
status … (no state:) … end status
  → CNL-GOVERNANCE-STATE-MISSING (STATIC)     FIX: status\n  state: sym(canonical)\nend status

provenance … agent: @agent:claude …
  → CNL-CANON-PRODUCER-NONCANONICAL / schema (STATIC)  FIX: by: @agent:claude  (the `agent` key was deleted)

# (a terminal transition to rejected/retracted with no cause: marker)
transition … to: sym(rejected) … (no cause:)
  → CNL-GOVERNANCE-TRANSITION-VERB (STATIC)   FIX: route via CQL reject/retract; the recorded transition carries cause: sym(not_accepted)/sym(erroneous)

object_ref: @entity:missing
  → CNL-REFERENCE-DANGLING     (STATIC)       FIX: reference an existing record
```

## C5. CNL decision table — intent → the one canonical CNL construct

| Real-world intent | Canonical construct |
|---|---|
| The city he lives in **changed** (content evolved). | Write a NEW record with a NEW id; its `status.supersedes` lists the old id. The predecessor's `status` becomes `state: sym(superseded)` with a `to: sym(superseded)` transition. **Never edit `core`. Never retract** (the old fact was true, it just evolved). |
| A claim **should never have existed** — error / mis-extraction / duplicate (incl. one already `canonical`). | Via **CQL `retract`** → records `state: sym(retracted)` + `cause: sym(erroneous)`. Not `reject`, not a bare transition. |
| A **not-yet-accepted** claim under review is declined. | Via **CQL `reject`** → records `state: sym(rejected)` + `cause: sym(not_accepted)`. Legal only from a reviewing state. |
| A claim was true and **stopped being true** (no replacement). | Supersede with a successor that closes `valid_to` (`none` → a `ts(…)`/`date(…)`); `valid_to` lives in immutable `core`, so close it via the successor, never in place. |
| A token from a controlled vocabulary (predicate, state, method, enum value). | `sym(token)`. |
| Human prose / free text. | `"double-quoted string"`. Never `sym()` a sentence; never quote a controlled symbol. |
| A whole-number count. | `int(n)`. |
| A measured / fractional / bounded-[0,1] value (confidence, salience, strength). | `dec(d)` in canonical spelling. Remember `int(1)` ≠ `dec(1.0)` for sealing. |
| An open / unbounded validity. | `valid_to: none` (EXPLICIT-NONE — write it, don't omit). |
| An optional field with genuinely no value. | If the type includes `none` (e.g. `valid_to`, `extends`) → write `none`. If it is a collection → **omit** the field (never `[]` for an absent 0..* with-none union). A plain scalar without `none` in its type → **omit** (a literal `none` there is `CNL-SCHEMA-NONE-NOT-IN-DOMAIN`). ABSENT ≠ `none` ≠ `[]` are three distinct states. |
| Naming the actor on provenance / transition / derivation. | `by:` everywhere. The `agent` key is deleted. |

---
---

# PART Q — CQL authoring (`.cql`)

## Q1. Orientation

A CQL module is `%cql 1.1`, an optional `%at ts(…)` evaluation pragma (required
iff the module is time-bearing — uses `now`/`today`/`age` or omits both travel
clauses), then one or more statements. Every statement closes with a labelled
`end <keyword>`. Paths are **always fully-qualified** (`f.core.content.x`); only
`f.id` and `f.kind` are bare. Literals use constructors (`limit int(20)`,
`at_least dec(0.7)`). Comparators are named words — **no symbolic operators**.
Every mutation names `into @base:…`, and all `into` targets in one module are
the same base.

## Q2. Per-statement skeletons (fixed frames)

**read** (the fixed clause order: `from` → `match…as` / `start with` →
`follow relation` → `filter` → `view` → `valid_at` → `recorded_at` →
`group by` → `having` → `order by` → `limit` → `offset` → `return`):
```cql
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    f.core.content.predicate equals sym(resides_in)
    f.core.confidence at_least dec(0.7)
  end filter
  view effective
  return
    f.core.content.object_ref as city
  end return
end read
```

**assert** (`status:` entry state is mandatory; `into` is required):
```cql
%cql 1.1
assert @preference:concise-replies
  status: proposed
  assertion: "Freddy prefers concise replies."
  content
    polarity: sym(likes)
    scope: "in chat"
    subject_ref: @entity:freddy
    toward_text: "concise replies"
  end content
  kind: sym(preference)
  provenance
    at: ts(2026-06-20T09:00:00Z)
    by: @agent:claude-opus-4-8
    method: sym(extracted)
    sources: [ @trace:session-1002 ]
  end provenance
  into @base:freddy-memory
end assert
```

**supersede** (`with new` inline successor form; `by` / `at` / optional
`reason` / `into`):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
supersede @fact:dubai-residence
  with new @fact:residence-marina
    status: proposed
    assertion: "Freddy resides in Dubai Marina."
    content
      object_ref: @entity:dubai-marina
      predicate: sym(resides_in)
      subject_ref: @entity:freddy
    end content
    kind: sym(fact)
    temporal
      valid_from: date(2026-06-01)
      valid_to: none
    end temporal
  end with
  by @agent:freddy
  at now
  reason "User reported a move to Dubai Marina."
  into @base:freddy-memory
end supersede
```

**transition** (block form only; no single-line form exists):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
transition @preference:concise-replies to canonical
  by @agent:freddy
  at now
  reason "Confirmed by user."
  into @base:freddy-memory
end transition
```

**reject** (no `to`-clause — the target state is fixed by the verb):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
reject @fact:rumor
  by @agent:curator
  at now
  reason "No corroborating source."
  into @base:freddy-memory
end reject
```

**retract** (same frame as reject; verb fixes the outcome):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
retract @fact:wrong-birthplace
  by @agent:curator
  at now
  reason "Birthplace was recorded in error; corrected by user."
  into @base:freddy-memory
end retract
```

**derive** (`source … end source` → `produce …` with `{path}` slots →
`using rule` → `into`; the source query is auto-stored as the produced record's
`provenance.derivation.query`):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
derive
  source
    match relation as r
    filter
      r.core.content.type equals sym(sibling_of)
      r.core.content.to references @entity:freddy
    end filter
  end source
  produce @fact:has-sibling-{r.core.content.from.id}
    status: submitted
    assertion: "{r.core.content.from.id} is a sibling of Freddy."
    content
      object_ref: @entity:freddy
      predicate: sym(sibling_of)
      subject_ref: r.core.content.from
    end content
    confidence: dec(0.95)
    kind: sym(fact)
  end produce
  using rule "Sibling relations are symmetric: if X is a sibling of Y then Y is a sibling of X."
  into @base:freddy-memory
end derive
```

**validate** (builtin checks and/or a rule-check with `match … as self`):
```cql
%cql 1.1
validate @base:freddy-memory
  at conformance strict
  check rule sym(residence_needs_source)
    match fact as self
    where self.core.content.predicate equals sym(resides_in)
    assert_that self.core.provenance.sources is_not_none
    message "Residence facts must cite a source."
    severity error
  end check
end validate
```

## Q3. CQL positive few-shot bank — every statement and clause once

**read + filter** (a full time-bearing module):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
# Find Freddy's current city.
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy   # inline comment
    f.core.content.predicate equals sym(resides_in)
  end filter
  return
    f.core.content.object_ref as city
  end return
end read
```

**boolean groups** `any … end any` (and `all`/`none`/`not`, all labelled-end,
whitespace-delimited, no braces; a single comparison stands alone):
```cql
filter
  f.core.content.subject_ref references @entity:freddy
  any
    f.core.content.predicate equals sym(resides_in)
    f.core.content.predicate equals sym(works_in)
  end any
  f.core.confidence at_least dec(0.7)
end filter
```

**traversal** (`start with … follow relation "name" <direction> as … to …`):
```cql
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing as e to project
  filter
    project.kind equals sym(entity)
  end filter
  return
    project.core.content.name as project_name
  end return
end read
```

**valid_at** (world-truth time-travel):
```cql
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    any
      f.core.content.predicate equals sym(resides_in)
      f.core.content.predicate equals sym(works_in)
    end any
    f.core.confidence at_least dec(0.7)
  end filter
  view effective
  valid_at date(2025-01-01)
end read
```

**recorded_at** (transaction-time slice: recorded-by, not-superseded-by `<instant>` — not a full belief snapshot, CQL §6.5) + `return as canon`:
```cql
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
  end filter
  recorded_at ts(2026-05-15T00:00:00Z)
  return as canon
end read
```

**group by + order by + aggregate** (return item list):
```cql
read
  from @base:freddy-memory
  match preference as p
  group by p.core.content.polarity
  order by count(p) descending
  return
    p.core.content.polarity as polarity
    count(p) as n
  end return
end read
```

**having + limit + offset + multiple travel + full traversal** (every read
clause at once):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing as e to project
  filter
    project.core.confidence at_least dec(0.5)
    any
      project.core.content.status equals sym(active)
      project.core.content.status equals sym(planned)
    end any
  end filter
  view effective
  valid_at date(2026-06-01)
  recorded_at ts(2026-06-15T00:00:00Z)
  group by project.core.content.status
  having
    count(project) at_least int(1)
  end having
  order by count(project) descending
  limit int(20)
  offset int(0)
  return
    project.core.content.status as status
    count(project) as n
  end return
end read
```

**parameterized read** (`$param` placeholders, bound out-of-band):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references $subject
    f.core.confidence at_least $min_confidence
  end filter
  return as canon
end read
```

**`in` list membership + `is_not_none` + `descending`** (range via
`at_least`/`at_most`; set via `in`):
```cql
read
  from @base:freddy-memory
  match preference as p
  filter
    p.core.content.subject_ref references @entity:freddy
    p.core.content.polarity in [ sym(loves), sym(likes) ]
    p.core.content.strength is_not_none
    p.core.content.strength at_least dec(0.7)
  end filter
  order by p.core.content.strength descending
  return
    p.core.content.toward_text as topic
    p.core.content.strength as strength
  end return
end read
```

**`match any`** (the kind-selector bareword — selects all kinds):
```cql
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match any as f
  view effective
  return as canon
end read
```

**validate — builtin checks**:
```cql
%cql 1.1
validate @base:freddy-memory
  at conformance governed
  check contradictions
  check references
end validate
```

**embedded `check:` value** (the single-line CQL condition-seq a CNL
Composition rule stores — note this is the *value* of a CNL `check:` field, the
one place CQL rides inside CNL):
```cql
check: all self.core.content.predicate equals sym(resides_in) self.core.provenance.sources is_not_none end all
```

## Q4. CQL negative bank — each paired with its exact error class.code

CQL errors are `class.code` (CQL §17). "parse-fail" = grammar reject; "STATIC"
= parses but fails a §17 static rule.

```
filter  f.core.confidence = dec(0.7)
  → syntax.unexpected_token        (parse-fail)  FIX: at_least / equals — no symbolic operators

filter  f.core.confidence at_least 0.7
  → syntax.noncanonical_literal    (parse-fail)  FIX: at_least dec(0.7)   (bare scalar — CLC rule)

filter  f.core.content.polarity between dec(0.1) dec(0.9)
  → syntax.unexpected_token        (parse-fail)  FIX: at_least dec(0.1) AND at_most dec(0.9)  (between deleted)

filter  f.core.content.polarity is_one_of [ sym(a) ]
  → syntax.unexpected_token        (parse-fail)  FIX: in [ sym(a) ]   (is_one_of deleted)

recorded_at now()
  → syntax.unexpected_token        (parse-fail)  FIX: recorded_at now   (now/today are barewords, no parens)

transition @fact:x to proposed by @agent:c at now into @base:b   (one line, no end)
  → syntax.statement_separator     (parse-fail)  FIX: block form with `end transition` (no single-line transition)

assert @fact:x … end assert      (no `into` clause)
  → syntax.unexpected_token        (parse-fail)  FIX: add `into @base:…` before `end assert`

filter  f.core.confidence at_least dec(0.7),    (trailing comma)
  → syntax.trailing_comma          (parse-fail)  FIX: drop the comma (boolean groups are whitespace-delimited)

transition @fact:x to rejected … end transition
  → governance.illegal_transition  (STATIC)      FIX: reject @fact:x (not-yet-accepted) OR retract @fact:x (erroneous)

transition @fact:x to superseded … end transition
  → governance.illegal_transition  (STATIC)      FIX: supersede @fact:x with new …

reject @fact:x   (where @fact:x is canonical)
  → governance.illegal_reject_source (STATIC)    FIX: retract @fact:x (canonical claims are retracted, not rejected)

assert @fact:fav-color … (id already in the base)
  → duplicate.id_exists            (STATIC)      FIX: supersede @fact:fav-color with new …

# two mutations targeting different bases in one module
supersede … into @base:a …  assert … into @base:b …
  → binding.multi_base_write       (STATIC)      FIX: one write base per module

filter  count(f) at_least int(1)   (aggregate outside return/having)
  → binding.aggregate_misplaced    (STATIC)      FIX: move the aggregate into a having or return clause

# (derive over many source rows with a static produce id — no {slot})
produce @fact:has-sibling   (no {…} interpolation)
  → syntax.produce_id_no_slot      (STATIC)      FIX: produce @fact:has-sibling-{r.core.content.from.id}

# (a time-bearing module that omits the %at pragma)
read … uses `now` … (no %at line)
  → temporal.evaluation_instant_required (STATIC) FIX: add %at ts(<utc>) after %cql 1.1
```

## Q5. CQL decision table — intent → the one canonical statement/clause

| Real-world intent | Canonical CQL |
|---|---|
| Replace a claim with a successor. | `supersede @old with new @new …` (or `with @existing`). |
| Withdraw a **not-yet-accepted** claim from a reviewing state. | `reject @id …`. |
| Withdraw an **erroneous already-recorded** claim (incl. `canonical`). | `retract @id …`. |
| Advance governance only (e.g. proposed → canonical). | `transition @id to <state> …`. Never `to rejected`/`to superseded`. |
| Infer new knowledge from existing records. | `derive … produce … using rule … into …`. |
| What was **actually true in the world** at a past instant. | `valid_at <instant>` (world / valid-time). |
| Which records were recorded-by and not-superseded-by a past instant (transaction-time slice). | `recorded_at <instant>` (belief / transaction-time). Never conflate with `valid_at`. NOT a full belief snapshot: the present-state effective view is not reconstructed as-of `<instant>` (CQL §6.5). |
| Current accepted truth (the default). | `view effective` (omit it to get the default). |
| What was **ever** accepted (incl. same-base-superseded). | `view canonical` + `view superseded` (superseded is reachable only from canonical). |
| Currently accepted but **not yet** superseded. | `view canonical`. |
| Everything under review. | `view pending`. |
| Full history incl. rejected/retracted/superseded. | `view all`. |
| A user-supplied value. | `$param`. |
| An inclusive numeric/temporal range. | `at_least <lo>` AND `at_most <hi>` (never `between`). |
| Symbol-set membership. | `in [ … ]` (never `is_one_of`). |

---
---

# HARD-TRAP do / don'ts (false-friends and anti-priors)

Where a model trained on JSON / YAML / SQL would be accidentally wrong.

| DON'T (false-friend) | DO (canonical) |
|---|---|
| `agent: @agent:claude` | `by: @agent:claude` — the `agent` key was **deleted**; `by` is the one actor key in provenance, transition, derivation, and every CQL mutation. |
| `confidence: 0.96` · `valid_from: 2026-06-19` · `polarity: likes` · `active: true` | `confidence: dec(0.96)` · `valid_from: date(2026-06-19)` · `polarity: sym(likes)` · `active: bool(true)` — a bare look-alike scalar is `CNL-LEX-BARE-SCALAR`. |
| A version string or id left bare/mis-typed: `version: 1.0`, `code: 08840-X` | Quote it: `version: "1.0"`, `code: "08840-X"`. A **string is never reinterpreted** into a number/date/bool; only a constructor sets a non-string type. |
| `int("5")` · `int(2024+1)` · `int(int(5))` · `dec(.5)` · `int(1_000)` · `dec(1e3)` | `int(5)` · `int(2025)` · `dec(0.5)` · `int(1000)` — the arg is ONE bare canonical literal token. |
| `dec(1)` · `dec(1.50)` · `dec(0.10)` · treating `int(1)` = `dec(1.0)` when sealing | `dec(1.0)` · `dec(1.5)` · `dec(0.1)` — one `.`, ≥1 fraction digit, no trailing zero. `int(1)` ≠ `dec(1.0)` for seal/dedup (they only compare-equal). |
| `height_cm: int` (bare type kw as a value) · `type: enum(active, done)` (call form) | Value: `height_cm: int(180)`. Schema: `type: enum values: [ sym(active), sym(done) ]`. The `(` is the value-vs-schema discriminator. |
| a bare `end` · `end canon` with no id · `end content` closing a `core` | Every `end` is labelled and matches its opener; a `canon` echoes its id: `end canon @fact:x`. |
| `content { predicate: sym(p) }` · a trailing comma · a `;` separator | Blocks are `content … end content`; braces are inline-map **values** only; no trailing comma; no statement separator. |
| `f.content.subject` · `f.state` · `f.confidence` (bare CQL paths) | Fully-qualified: `f.core.content.subject_ref` · `f.status.state` · `f.core.confidence`. Only `f.id` and `f.kind` are bare. |
| Omitting `status`/`state`; writing `meta.default_state` | `state` is ALWAYS required: `status … state: sym(canonical) … end status`. No `default_state`, no inference. |
| `{ b: int(2), a: int(1) }` · duplicate keys · a quoted/constructor map key | Map keys are bare symbols, unique, ascending NFC order, values self-typed: `{ a: int(1), b: int(2) }`. |
| `transition … to rejected` · inventing a `withdraw` verb · rejecting a fact that merely evolved | Route via the named verb: `reject` (not-yet-accepted) or `retract` (erroneous). A fact that evolved → `supersede`. |
| an `assert`/`supersede`/`transition`/`reject`/`retract`/`derive` with no `into`, or two distinct `into` bases in one module | Every mutation names `into @base:<id>`; all `into` targets in a module are the **same** base. |
| a time-bearing module without `%at`; `now()` / `today()` with parens | Declare `%at ts(<utc>)` after `%cql 1.1` iff time-bearing; `now` and `today` are barewords — no parentheses. |
| `=`, `==`, `<`, `>`, `&&`, `!`, `between`, `is_one_of`; a single-line `transition` | Named comparators only; ranges via `at_least` + `at_most`; membership via `in`; `transition` is block form with a labelled `end`. |
| emitting a bare JSON number in the JSON projection (`"confidence": 0.96`) | JSON numbers are **tagged strings**: `"confidence": "dec:0.96"`, `"kind": "sym:fact"`, `valid_to none` → `null`. |

---

# Round-trip self-check (the emit ritual)

For every record or statement, before you finalize:

1. **emit** your `.canon` / `.cql` text.
2. **JSON-canonicalize** it and check: `"confidence": "dec:0.96"` (not `0.96`)?
   `"kind": "sym:fact"`? `"@entity:freddy"`? keys NFC-sorted? `none` → `null`?
   no bare numbers?
3. **CCTF-print** it: two-space indent, one member per line, members in
   ascending NFC code-point order, every `end` labelled, `canon` id echoed, no
   trailing comma.
4. **Does my text == its CCTF?** If not, replace my text with the CCTF.
5. A surviving JSON diff between my-text and its round-trip means a
   **literal-typing** bug — most often a string that should be a `sym(…)`, a
   missing constructor, or an out-of-order map key. **Fix the constructor, not
   the layout.** Seal/equality is over canonical JSON; text-equality is over
   CCTF; the two are independent.

*End of SKILLS.md. On any conflict, CNL/1.1 and CQL/1.1 win (clause 0.1).*
