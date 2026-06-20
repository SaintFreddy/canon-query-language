# Canon DSL — Locked Product Decisions (2026-06-19)

These four decisions are **binding constraints** on all remaining design and implementation. Every change must comply.

## DEC-1 — Sequencing
Close the residual-gap "second wave" first (design concrete fixes, converge the full change-set), **then** implement: rewrite both specs in place + author `SKILLS.md` + ship machine-verifiable artifacts (conflict-free grammar, JSON Schema for the object model, conformance corpus with positive **and** negative examples). Finish with a final re-audit that must return **zero** findings.

## DEC-2 — Literals: FULL self-typing constructors
Every non-string scalar carries a mandatory prefix constructor that fixes its type at the literal site:
`int(…)`, `dec(…)`, `bool(…)`, `date(…)`, `ts(…)`, `dur(…)`, `sym(…)`. Strings stay double-quoted `"…"`; references stay `@ns:id`; `none` stays a bare keyword.

Mandatory guards (close the cast-habit / collision risks the audit raised):
- A constructor's argument is a **single bare canonical literal token only** — no expression, no string→number coercion (`int("5")` is rejected), no arithmetic (`int(2024+1)` rejected), no nesting. Negative examples required.
- Exactly one canonical spelling per value (no `1_000` vs `1000`, no `1e3`, no trailing-zero variance beyond the pinned form).
- **Resolve the visual collision** between value-position scalar constructors (`int/dec/sym/…`) and schema-position type-expression constructors (`enum(…)`, `ref(…)`, `list(…)`, `map(…)`) so the data/schema fence stays crisp and locally decidable.

## DEC-3 — Breakage: collapse to one canonical way, keep names
Reach **exactly zero** admitted relaxations (true one-canonical-way), **but** preserve current keyword spellings wherever a rename is not strictly required; minimize public-surface churn.
- **Keep `reject` and `retract` as two keywords** (do NOT introduce a new `withdraw` verb). Make their distinction **machine-visible and non-overlapping**: each maps to a fixed cause/origin (`reject` = a not-yet-accepted claim from a reviewing state; `retract` = an erroneous already-recorded claim, incl. from `canonical`). Forbid the bare `transition … to rejected` third path. One canonical statement per situation.
- Delete pure aliases/duplicates (`is_one_of` → use `in`) and convenience relaxations that block one-way: `between` (→ `at_least` + `at_most`), the single-line `transition`, inline-vs-block boolean (keep block groups), bare-vs-qualified paths (fully-qualified only), optional `;` / trailing commas / base-clause elision, optional `end` labels (labels mandatory).
- Keep the familiar statement/clause keywords (`read/assert/supersede/transition/derive/validate`, `match/filter/view/return/…`).

## DEC-4 — YAML: keep, pinned hard
Retain `.canon.yaml` and `application/vnd.canon+yaml`, but constrain to **canonical sorted-key form only**: forbid YAML implicit type-guessing, anchors/aliases, duplicate keys, and author key-order freedom. YAML is a machine projection of the canonical JSON object model, never an authored surface. (`.canon` text = sole authored surface; canonical JSON = sole seal/equality substrate.)

## Carried-forward defaults (minor open questions, resolved by me unless you object)
- **Actor key:** standardize on a single key everywhere; default **`by`** (already used in `transition` + CQL mutations; fewer edits). Delete the `agent`-as-alias note.
- **State default:** `state` is **always required** (per L8 "nothing optional"); no silent `default_state` inference. `meta.default_state` removed.
- **Numeric model:** one arbitrary-precision **`dec`** semantics + integer `int`; forbid IEEE-754 round-tripping in conformant serializers; `int`/`dec` are distinct types with defined cross-type comparison rules.
