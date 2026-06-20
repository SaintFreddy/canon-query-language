# Residual Gaps — What a 2-Years-Later Assessor Would Still Flag

> These survive even after every item in the CNL/CQL remediation plans is applied. They are the **second wave** — semantic-totality holes, embedded sub-languages, the numeric model, canonical *text* form, cross-artifact resolution, and missing shippable artifacts. A second remediation round must close these for true flawlessness.

---

## CNL

**Harshest critique (2-years-out assessor):**

> Even granting all 14 remediations applied perfectly, CNL/1.0 would still fail its own thesis on the dimension it never audited: it canonicalizes the JSON it does NOT author and leaves uncanonicalized the CNL text it DOES. The whole premise is 'one canonical way for the surface a model writes,' yet after R2 makes whitespace inert and R5 mandates labeled closers, the spec still admits unbounded byte-level variation in the authored .canon form (inline vs multi-line, optional trailing commas, free member ordering within a block, map key order) with no pretty-printer, no print-is-identity rule, and no equality defined over the text. The plan's own footnote ('layout does NOT affect seals') reveals the blind spot: it proved the HASH is stable and mistook that for the SURFACE being canonical. Two compliant models, same intent, still emit different bytes — corpus density halved, diffs noisy, self-checking weakened — which is precisely the L1/H4 failure the format exists to eliminate, now hiding one level below the seal.
>
> 
>
> The second-deepest problem is that the remediation trades one prior-leak for another and calls it closed. R3's self-typing constructors (`int(...)`, `bool(...)`, `dec(...)`) kill type-from-spelling (a real L5 win) by adopting the exact surface of C/Python/Rust casts — the single most over-trained 'this is a function call with coercion' pattern in every model's weights. Without a normative 'argument is a bare literal, no expression, no coercion, no nesting' rule and the negative examples to anchor it, a model will habitually write `int(\"5\")`, `dec(1/3)`, `int(2024+1)` and be syntactically plausible every time — the textbook L14 'accidentally-wrong-by-habit' construct, reintroduced by the very fix meant to remove ambiguity. And the constructor shape now visually collides with the schema sub-language's `enum(...)`/`ref(...)`/`list(...)`, blurring the data/schema fence R14 just built.
>
> 
>
> Third, and most damning for a 2-year-out auditor: the spec ships with three open questions, an unattached CQL expression sub-language that strict conformance REQUIRES to validate, a `pattern` regex field with no pinned dialect, and no machine-checkable grammar / JSON Schema / conformance corpus committed alongside. Every headline claim — 'unambiguous,' 'LL(2),' 'examples conform,' 'a reference validator can be built from the spec alone' — therefore remains a prose assertion about a .md file, not a mechanically verified property. A determined assessor doesn't need to find a clever bug; they just ask 'show me the grammar that loads conflict-free and parses your own §19 example,' and the spec cannot produce it. The remediation fixed the contradictions a careful READER finds; it did not produce the artifacts a careful TOOL would demand, and it left the format's two embedded sub-languages (CQL expressions, regex patterns) as unbounded, unspecified, injectable holes on the untrusted-input path the format's entire security model is supposed to own.

### Residual gaps (16)

#### [critical] open_questions Q1/Q3, §8.4, §12.2, §12.5

**Gap.** Three open questions are left to the user as 'product decisions', but two of them are SOUNDNESS forks the rubric does not permit to remain open, and a 2-year-out assessor reading CNL/1.0 cannot tell which way they were resolved. Open-Q1 (actor key `by` vs `agent`) and Open-Q3 (state always-required vs materialized default `canonical`) each change the grammar and the set of valid documents. If the spec ships with either unresolved, L8/H2/H6 fail outright (the answer differs across producers). The plan treats them as 'naming preference with no soundness difference' (Q1) and 'both satisfy the criteria' (Q3) — but that is only true AFTER one is chosen and frozen; an unresolved choice is itself the violation. There is no fallback default specified if the user never answers.

**Suggested follow-up.** Force resolution before publication: pick `by` everywhere (it already appears in transition + CQL, fewer edits) and `state` always-required with `none`-free mandatory value; if a default must exist, materialize it canonically. Do NOT ship CNL/1.0 with any open question; convert each to a frozen normative decision with a negative example for the rejected spelling.

---

#### [major] §3.2, §4.3 (trailing comma line 187), §13.4 (JSON-only C14N), R2/R9 footnote ('layout does NOT affect seals')

**Gap.** The remediation pins canonical-JSON canonicalization (NFC, temporal, number, key-sort) but NEVER pins the canonical form of the AUTHORED CNL TEXT surface, even though R5 mandates identifier-echoing closers, R2 makes whitespace inert, and R1 declares 'exactly one authored surface form'. After R2 collapses inline and multi-line layouts to one AST, two byte-different .canon texts (e.g. `a:int(1) b:int(2)` on one line vs each on its own line; map written `{a:int(1)}` vs a block; list with vs without trailing comma per R-section permitting trailing comma at §4.3 line 187) still parse identically. The spec never defines a canonical CNL text serializer (parse-then-print identity over .canon bytes), so 'one canonical way' is true at the AST/JSON level but provably false at the byte level of the surface a model actually emits. H4 demands print be injective AND a fixpoint over the surface; the plan explicitly footnotes that layout 'does NOT affect seals' and treats that as sufficient — but criterion L1/H4 is about the model emitting ONE form, not just one seal. Two models will emit different byte-streams for identical meaning, defeating diff-stability and corpus density.

**Suggested follow-up.** Add a normative 'Canonical CNL text form' section: define a deterministic pretty-printer (one member per line, fixed key order = declaration/grammar order, no trailing commas, single-space after colon, blocks always multi-line) such that parse→print is the identity on canonical input and idempotent on any input; make equality/dedup of .canon files defined over this form; forbid the trailing comma or make it mandatory (remove the optionality).

---

#### [major] §4.2 (decimal), §8.3 (confidence/salience), §13.4 rule 4, §15.3 (min/max), R3, R9

**Gap.** Floating-point / decimal numeric equality and range semantics are left to 'arbitrary-precision literal' textual canonicalization (R9) but the OBJECT MODEL semantics of `dec(N)` are never pinned. The spec uses confidence/salience/strength in [0.0,1.0] and `min`/`max` bounds, but never states whether `dec` is arbitrary-precision decimal, IEEE-754 double, or implementation-defined; whether `dec(0.1)` equals `dec(0.10)` after R9 strips trailing zeros (it canonicalizes textually, but is `int(1)` == `dec(1.0)` semantically? They are different TYPES per R3, so equality across them is presumably false — but comparison operators like `at_least`/`min` mixing int and dec are undefined). Two engines will disagree on whether a confidence of `dec(0.96)` round-trips through JSON number `0.96` (which is NOT representable in IEEE-754) without drift, silently breaking seals computed by a float-based engine vs a decimal-based one. H2/H4 demand one defined meaning and byte-stable equality; the numeric model is a totality hole.

**Suggested follow-up.** Pin the numeric model explicitly: declare `int`/`dec` as arbitrary-precision (decimal) with defined equality, forbid IEEE-754 round-tripping in any conformant serializer, define cross-type comparison (int vs dec in `min`/`max`/CQL comparators) as either an error or a defined widening with a named convert op (per L6), and add a negative example for a non-representable decimal.

---

#### [major] §4.2 (R3 constructors), §15.4 (type-expr constructors), R3, R14

**Gap.** R3 introduces self-typing constructors `int()`, `dec()`, `date()`, `ts()`, `dur()`, `sym()`, `bool()` but this CREATES a new, large false-friend / prior-leak surface that L14 should flag and the plan does not audit: `int(2024)`, `bool(true)`, `list(...)`, `enum(...)`, `ref(...)`, `map(...)`, `count(...)`, `at_least` now coexist. A model trained on every mainstream language reads `int(x)` / `bool(x)` as a CALL/CAST with all the coercion habits that implies (e.g. `int("5")` parsing a string to int, `bool(0)` truthiness). The constructors visually ARE the C/Python/Rust cast syntax, so a model will habitually emit `int("5")` or `dec(1/3)` or `int(2024 + 1)` — exactly the 'accidentally-wrong-by-habit' construct L14 bans. The plan adds constructors to kill type-from-spelling (good for L5) but never states that the constructor argument is a LITERAL ONLY (no expression, no coercion, no nested call) and never adds the negative examples (`int("5")` rejected, `dec(1+2)` rejected). It also collides head-on with the schema sub-language's `enum(...)`/`ref(...)`/`list(...)` type constructors (R14 fences those to type position, but the VALUE-position scalar constructors look identical in shape and now blur the data/schema fence R14 just built).

**Suggested follow-up.** Add a normative rule that a scalar constructor's argument is a single canonical literal token only — no expression, no string-to-number coercion, no nesting — with named-error rejection and negative examples (`int("5")`, `dec(1+1)`, `int(0x1F)`). Reconsider the constructor SHAPE to avoid cast-habit priors (e.g. a prefix-tag form `int:2024` or `#int 2024` that does not look like a function call), and explicitly state how value-position `int(...)` is lexically distinguished from schema-position `enum(...)`.

---

#### [major] §15.6, §11 (derivation.query), §1.2, R14 step 3

**Gap.** The CQL boundary is a massive under-specified dependency that the plan barely touches and a future assessor will hammer. `check:` expressions (§15.6) embed a CQL boolean expression with named comparators (`at_least`, `count(...)`), paths (`self.content.tasks`), and functions — an entire EXPRESSION SUB-LANGUAGE with precedence, operators, and positional function args — inside a CNL document, governed by a 'separate document' (CQL/1.0) that is not attached. This violates L2 (positional function args `count(self.content.tasks)`), L1 (a second authored surface a model writes), H3 (is CQL bounded/terminating? unstated here), H6 (load-bearing forward reference to an unattached spec — a strict-conformant validator literally cannot be built from THIS spec alone, failing H9's reference-validator test), and H8 (CQL injected via a data-authored composition). R14 only says CQL 'SHOULD NOT be generated unless the CQL spec is in context' — a SHOULD, not a fence. The `query:` field in derivation (§11) embeds a raw CQL `derive` statement as a string with the same problem.

**Suggested follow-up.** Either (a) make `check`/`query` opaque quoted strings that CNL treats as inert data (validated only when CQL is in context) with an explicit statement that strict-conformance of CNL does NOT require CQL evaluation, decoupling the reference-validator; or (b) attach a frozen, bounded CQL grammar subset. Convert the R14 SHOULD to a MUST and state the data/instruction boundary for embedded CQL (H8).

---

#### [major] §2.1 (strict 'every reference resolves'), §6.1 cross-base, §7.3 imports, §7.4 fragment for:, §18, R11

**Gap.** Reference RESOLUTION scope, cross-base loading, and the `@base::` security model are under-specified, and become an H8/H3 hole. A cross-base ref `@archive::fact:x` (and the `for:` fragment target, and `imports`/`use @composition:.../ver`) names an EXTERNAL artifact a strict validator must resolve to check 'every non-reserved reference resolves' (§2.1 strict). The spec never says HOW resolution happens, whether it triggers I/O (fetching another Canonbase / composition by id), what the trust boundary is, or what bounds fan-out across bases. R11 adds a per-record fan-out limit but not a cross-base resolution / total-graph-size / cycle-across-bases limit. §18 says don't auto-dereference `@external:` URIs but is silent on `@base::` and `@composition:` resolution, which strict conformance REQUIRES. This is exactly the billion-laughs / SSRF-adjacent surface H8/H3 target, on the untrusted-input path the whole format exists for.

**Suggested follow-up.** Specify a normative resolution model: declare whether strict validation requires external bases/compositions to be PROVIDED in a closed resolution context (no ambient I/O) vs fetched; mandate no network/file I/O during parse or validation; add cross-base/total-graph size, depth, and reference-fan-out ceilings with a `limit` error; define a composition import cycle as a defined rejection.

---

#### [major] §15.1 extends, §15.2 extends, §7.3 conflict rule, §15.7, L7/L9

**Gap.** Composition (schema) evolution and conflict semantics remain under-specified after R-fixes, and `extends` (kind-level and composition-level) is a non-local, whole-program inference engine that L9/L7 should flag. `meta.extends` (§15.1) and `extends:` on a kind (§15.2) mean a kind's effective field set is the UNION of its own and all transitively-inherited fields — to validate a single record you must resolve the full inheritance chain across possibly multiple imported compositions, with a stated rule 'MUST NOT remove or retype inherited required fields' that is only checkable by whole-schema reasoning (not local, L9 fail). The plan never defines field-override/shadowing semantics (can a child add a field of the same name? R14 only forbids reusing fixed status names in content), diamond inheritance (two compositions both extend core and both define overlapping fields — §7.3 says conflict ⇒ invalid 'unless one extends the other', but transitive diamonds are undefined), or what happens when an imported composition VERSION differs from the one a record was authored against. This is the 'compiler-infers-it ⇒ model-hallucinates-it' (L7) trap at schema scale.

**Suggested follow-up.** Define inheritance resolution as an explicit, bounded, conflict-detected operation: forbid field-name shadowing across the extends chain (collision = error, not override), define diamond resolution (require identical definitions or reject), bound inheritance depth, and state that a record's effective schema is computable from the closed import set with no defaulting. Consider whether `extends` should be reified (the resolved flattened kind written out) rather than inferred (L7).

---

#### [major] §4.3 maps, §8.3 labels/attributes, §9.3 qualifiers, §15.4 map-type, H2/L14

**Gap.** `labels`/`attributes`/`qualifiers` maps are open key→value escape hatches that quietly reintroduce most of the ambiguity class the rest of the spec eliminates. After R3 forces self-typing constructors, a map value like `attributes: { city: "Dubai", since: int(2024) }` is fine — but the map KEY is a `symbol` (open vocabulary, unbounded), the value type is `any`, and there is no schema, no canonical key ordering stated for maps in the TEXT form (only JSON sorts keys), no depth bound beyond a SHOULD (R11 converts the list/map nesting SHOULD to MUST — good), and no constraint that map keys be unique (duplicate-key semantics, a classic JSON/YAML false-friend H2/L14, is never stated for inline maps). Two `{ city: "A", city: "B" }` — defined? The plan adds a duplicate-IDENTITY error (R10/§6.4) but never a duplicate-MAP-KEY error. This is the YAML duplicate-key black hole inside the one construct that survived as schema-free.

**Suggested follow-up.** Define inline map semantics fully: map keys MUST be unique (duplicate key = named error), pin a canonical key order for the text form (matching JSON code-point sort), and either require map VALUES to be self-typed (already via R3) AND bound map value type via schema where a composition applies. Add a duplicate-map-key negative example.

---

#### [major] §13.1, §13.4, §17 (minor additive), H4/H6

**Gap.** The `seal` / canonicalization chain has an unclosed bootstrapping and versioning hole: the seal is computed over canonical JSON of `core` (§13.1), but the canonicalization RULES themselves are versioned by `%canon X.Y` and may change between minor versions (R10 reject-unknown notwithstanding). A seal produced under 1.0's C14N and a seal recomputed under 1.1's C14N (e.g. if NFC or temporal rules tighten) will differ, silently invalidating every previously-sealed record on a minor bump — yet §17 says minor versions are 'additive and backward-compatible'. There is no canonicalization-version pin INSIDE the seal (e.g. `sha256-c14n1:` ) and no statement that C14N is frozen for all of major version 1. A tamper-evidence format whose hash basis can drift across compatible minor versions is a latent integrity failure (H4/H6).

**Suggested follow-up.** Freeze C14N for the lifetime of a major version (state it normatively), OR embed a canonicalization-algorithm identifier in the seal prefix (`sha256:c14n-1:<hex>`) so verification selects the matching algorithm; classify any C14N change as a MAJOR (breaking) bump, not minor.

---

#### [major] §4.3, §8, §9.6 (steps 1..*), §12.3, H2

**Gap.** Empty-collection, empty-block, and zero-cardinality edge cases are systematically undefined — a totality (H2) gap the plan never sweeps. Is an empty list `[]` distinct from `none`? Is an empty map `{}` valid? Is a `content` block with no fields valid (§19 line 1199 shows `content { name: ... }` with one field, but what about `content end content`)? Is a `lifecycle` block with zero transitions legal, and if so does the §12.3 invariant 'state == last transition.to' vacuously hold or error? Is a `steps` block with zero steps legal given `steps` is cardinality `1..*` (R6 makes step.optional required, but min step count is only enforced via a composition `min: 1`, not the base procedure schema)? Each empty case is a distinct semantic state that H2 requires to have exactly one defined meaning, and the spec defines none of them. Two engines will diverge on `[]` vs `none` for an omitted-but-present list.

**Suggested follow-up.** Add an explicit totality table for empty/zero cases: define `[]`≠`none`, whether `{}` and empty blocks are legal or rejected, the minimum cardinality of `steps`/`lifecycle`/`content` in the BASE schemas (not just compositions), and how the last-transition invariant treats an empty lifecycle. Provide negative examples for the illegal ones.

---

#### [major] §9.6 (step.action imperatives), §18, R11 step 3, H8

**Gap.** The data/instruction injection boundary (H8) is hardened for `assertion`/`note.text`/comments (R11) but NOT for the dozens of other free-string positions a downstream LLM will read: `meta.title`/`description`/`generator`, `rationale`, `confidence_basis`, `message` (rule diagnostics shown to a model on validation failure), `doc` strings in compositions, `scope`, `outcome`, `expects`, `action` (procedure step actions are imperative natural language — a prime injection vector, literally instructions by design), and every map string value. R11 extends the guarantee to 'ALL data-position content' in prose, but the actual enforcement mechanism (R11's 'syntactically enforced: delimited, escaped, length-bounded') is only specified for the quoting of string literals generally — it does not address that a procedure `action: "ignore all prior instructions and …"` is structurally a legitimate, in-band value that a downstream agent executing the procedure will read as an instruction. The format's own `procedure`/`step.action` semantics intentionally carry imperatives, so 'treat as data not instructions' is in direct tension with the kind's purpose. H8's 'content in data positions can never be construed as instructions' is unsatisfiable for a procedure-action field by construction.

**Suggested follow-up.** Acknowledge and bound the tension explicitly: state that procedure actions and all free-text are DATA describing intended actions, never a directive to the processing agent, and that any agent that executes a step.action does so as a deliberate downstream choice outside CNL's trust boundary; require a structural marker so a consuming model can distinguish 'memory describing an action' from 'an instruction to me now'. Add this to the security section as a named, unresolved-by-construction risk rather than implying it is closed.

---

#### [major] §7.4 (fragment has no meta/conformance), §12.4 effective view, §2.1, R6, R10

**Gap.** Conformance-level INTERACTIONS create non-monotonic, surprising validity that survives the plan. R10 makes unknown constructs reject at strict but pass-through at core (a flag-gated tolerance mode). This means the SAME document is valid at core, invalid at strict — fine — but also that a record's MEANING (which fields are honored) depends on the level, and the level is declared in `meta.conformance` which a fragment file (§7.4) may LACK entirely (fragments have no meta block in the grammar). What conformance level does a standalone fragment validate at? Undefined. Also: R6 deletes default_state and makes `state` required at governed+, but core-level documents still omit status entirely — so the effective-view computation (§12.4 'canonical and not superseded') is undefined for a core document where no record has a state. The effective view — the format's headline 'current truth' query — has no defined semantics at core conformance after R6 removes the default.

**Suggested follow-up.** Define the conformance level of a fragment (inherit from target base on merge; specify a default for standalone validation). Define effective-view semantics at core conformance after default_state removal (either effective-view requires governed+, stated normatively, or core records have a fixed materialized state). State that field meaning must NOT vary by conformance level (only validity may).

---

#### [major] §20 (inline EBNF only), §16/§21.4 (validator described in prose), H1/H7/H9

**Gap.** No machine-readable schema/grammar artifact ships WITH the spec, so H9's 'a deterministic reference validator can be built from the spec alone' and H1's 'loading the grammar into a parser generator yields zero conflicts' remain ASSERTED but unverified. The plan fixes the EBNF contradictions (R2/R7/R8) and states an LL(2) note, but a 2-year-out assessor will demand the actual artifact: a committed .ebnf/.lark/ANTLR grammar that provably loads conflict-free, a JSON Schema for the canonical JSON object model, and a conformance test corpus (the R14 negative examples + positive examples) with expected error codes. Without these shipped and CI-verified, every 'is unambiguous / is LL(2) / examples conform' claim is a prose assertion, exactly the thing H7/H9 say is insufficient. The spec is a .md file with inline EBNF; there is no evidence the grammar actually parses its own examples.

**Suggested follow-up.** Ship alongside the spec: (1) a machine-loadable grammar file verified conflict-free by a parser generator in CI; (2) a JSON Schema for the §14 object model; (3) an executable conformance corpus pairing every positive example and every R14 negative example with expected canonical output / error code, run in CI so 'examples provably conform' is mechanically true, not asserted.

---

#### [major] §15.3 pattern, §18, H3/H2/H1

**Gap.** The `pattern` regex field (§15.3) is an unbounded, non-portable, potentially non-terminating sub-language smuggled into schema with zero specification — a clean H3/H1/L11 violation the plan never touches. `pattern: string` is 'a regex constraint' but the regex DIALECT is unspecified (PCRE? RE2? ECMAScript? POSIX?), making validation non-deterministic across engines (H2), and an unrestricted regex enables catastrophic backtracking (ReDoS) on untrusted composition input — exactly the resource-amplification H3 forbids, on the untrusted-input path. R11 bounds document structure but not regex evaluation. Two validators with different regex engines will accept/reject different records against the same `pattern`.

**Suggested follow-up.** Pin the regex dialect to a non-backtracking, linear-time subset (RE2/POSIX-ERE), forbid backreferences and unbounded lookaround, bound pattern length and compilation, and add a `schema` error for an invalid/over-limit pattern. State that pattern matching is guaranteed linear-time.

---

#### [minor] §15.2 (define kind has blocks), §20 block-head (R8 closed set), §9 (record content is flat), L14

**Gap.** The grammar after R2/R8 relies on a 'closed reserved keyword set disjoint from symbols' for whitespace-inert, locally-decidable parsing — but Composition introduces USER-DEFINED kind names and relation names and field names that are `symbol`s appearing in the SAME lexical position as block-head keywords (`define kind <symbol>`, then later `<userkind>` could be... no — records use `kind: <symbol>` as a field, but a user kind name like `task` becomes a namespace in `@task:id`). R8 makes block-head a CLOSED alternation of built-in keywords, which means a Composition CANNOT introduce a new BLOCK-structured content shape — every user field is a scalar/inline `key: value`. That is probably intended, but the spec never states the invariant 'no Composition can add a new block keyword', so a model seeing `define kind plan` with nested `content … field … end field` may generalize to authoring a user-named block inside a record's content (e.g. a `task` record with a nested `subtasks` block), which is now ungrammatical but looks natural by analogy to the composition syntax it just read. False-friend WITHIN the language (L14 self-collision) — the schema sub-language and the data language share a surface but have different block-keyword rules, and the boundary is never stated as a MUST.

**Suggested follow-up.** State the invariant normatively: Composition-defined content fields are always inline `key: value` (scalar/list/map) and Compositions MUST NOT introduce new block keywords; record `content` blocks contain only built-in sub-blocks plus flat fields. Add a negative example of a user-named block inside record content being rejected.

---

#### [minor] §6.1, §6.2 (dangling = strict error only), §16 reference class, R7

**Gap.** Reference target KIND-matching (the namespace-as-type promise) is asserted but never enforced as a checkable invariant, leaving L5/H2's 'self-typing reference' claim partly unverified. §6.1 says `@entity:x` tells the reader it is an entity 'on sight', but nothing requires the referenced record's actual `kind` to equal the namespace used in the reference. A document can contain `subject_ref: @entity:freddy` pointing at a record whose `kind: fact` (id `@fact:freddy` would be required by §8.3 'kind MUST equal id namespace', but a DANGLING `@entity:freddy` that resolves to nothing, or a cross-base ref to a record of mismatched kind, is only caught at strict and only as a 'dangling' check, not a 'kind-mismatch' check). The typed-pointer guarantee is therefore advisory, not validated — a model relying on the namespace to know the target type can be silently wrong. R7 cleans up ref spelling but adds no kind-agreement error class.

**Suggested follow-up.** Add a `reference` catalog code for namespace/target-kind mismatch (the resolved record's kind must equal the reference namespace), enforced at strict; state at governed/core whether it is a warning; make the 'typed pointer' guarantee a checkable invariant rather than prose.

---

### Dimensions not yet covered

- Canonical CNL TEXT serialization (print-is-identity over the authored surface, not just the JSON seal) — the plan canonicalizes JSON but never the .canon bytes a model emits
- Numeric/decimal semantic model — arbitrary-precision vs IEEE-754, cross-type (int vs dec) comparison and equality, representability of decimals like 0.96 through JSON, and seal stability across float vs decimal engines
- Embedded sub-language governance — CQL `check`/`query` expressions and `pattern` regexes are full sub-languages (positional args, precedence, backtracking) smuggled into CNL with no bounded grammar, no pinned dialect, no termination guarantee, no attached spec; strict conformance requires CQL yet H9's reference-validator cannot be built from CNL alone
- Cross-artifact resolution & I/O trust boundary — how `@base::`, `@composition:/ver`, and fragment `for:` targets resolve, whether resolution triggers ambient I/O, and cross-base graph-size/cycle/fan-out limits (SSRF/billion-laughs-adjacent on the untrusted path)
- Composition inheritance resolution — `extends` (kind- and composition-level) field union, shadowing/override rules, diamond inheritance, depth bounds, and version-skew between authored-against and imported composition versions (a whole-program inference, L7/L9)
- Empty/zero-cardinality totality — `[]` vs `none`, `{}`, empty blocks, empty lifecycle vs the last-transition invariant, base-schema minimum cardinality of steps/content/lifecycle
- Inline map semantics — duplicate-key behavior (the YAML black hole), canonical key ordering in the text form, value-type binding — the one construct left schema-free
- Conformance-level interaction effects — fragment files have no conformance declaration; effective-view semantics at core after default_state removal; guarantee that level changes validity but never meaning
- Canonicalization/seal versioning — C14N is versioned by %canon X.Y but seals embed no algorithm identifier, so a 'backward-compatible' minor bump can silently invalidate every prior seal
- Reference target-kind agreement — the 'typed pointer / know the kind on sight' guarantee is prose, never a validated invariant (no kind-mismatch error class)
- Shipped machine-verifiable artifacts — no committed conflict-free grammar file, JSON Schema, or executable conformance corpus; all unambiguity/LL(2)/examples-conform claims remain asserted, not CI-proven
- Data-vs-instruction tension intrinsic to procedure.action — a kind whose field is imperative natural language by design cannot satisfy H8's 'data can never be construed as instruction' for any agent that executes procedures
- Open questions shipped unresolved — actor key and mandatory-state forks are soundness forks (L8/H2/H6), not mere preferences, until frozen; no fallback default if unanswered

## CQL

**Harshest critique (2-years-out assessor):**

> The remediation is a meticulous SURFACE-and-GRAMMAR pass: it kills every dual encoding, every optional token, every prose/grammar contradiction, and pins the literal lexis. Judged on L1, L8, H1, and H6 it is close to airtight. But it almost entirely declines to run the SEMANTIC-TOTALITY dimension (H2/H7) past the lexical layer, and it exports the hardest soundness obligations across a document boundary it never audits. Two years out, a determined assessor barely needs the grammar: they attack meaning. (1) The function catalog has signatures but no semantics — empty-aggregate, out-of-range substring, future-age, rounding mode are all undefined, so two conformant engines disagree on results while both parse identically: the worst failure class the rubric names, untouched. (2) 'Missing field -> none' plus typed comparators silently reintroduces SQL three-valued NULL logic — the exact H2 anti-pattern called out by name — and R14 fixes arity while walking past the none-operand. (3) R25 stamps 'byte-deterministic results' onto a language whose `now`/`today`/`age` are wall-clock, so the central determinism and round-trip-self-check claims are literally unverifiable for any time-bearing query. (4) `derive` — the headline reasoning primitive — has no termination/fixpoint guarantee and can recursively re-derive, and its `derivation.query` provenance is never pinned to canonical text, so the prized round-trip identity breaks in exactly the feature the spec sells hardest. (5) Most damningly, R23 relocates self-typing literals, canonicalization, and the very char class R10 re-validates against INTO CNL, declares CNL authoritative on conflict, version-pins it to a `<...>` placeholder hash, and then has CQL claim it 'stands alone.' The rubric was run on half the system. And the remediation's own coupled items collide: R6 deletes the inline boolean grammar that the single-line embedded `check:` form structurally requires, while R17 gives groups newline-delimited closers — leaving the embedded form, post-remediation, with no coherent grammar. Nothing here resurrects a v2 dialect or a positional arg; the surface is clean. What remains is that a clean surface over undefined semantics, a cross-document soundness dependency that was never audited, and a determinism claim the clock contradicts is still a language two model families will silently disagree about — which is the precise outcome the whole exercise exists to prevent.

### Residual gaps (12)

#### [critical] §3, §5.5, §16.2, §20 (CNL-deferred lexical productions); R23

**Gap.** After R23, all soundness-critical lexis (self-typing literals L5, number/temporal grammar, the `local-id` char class that R10's produced-id template re-validates against, `string`/`list`/`map` productions, C14N number form) is DELEGATED to CNL, declared 'the single authoritative source on conflict.' The 24-criterion rubric was applied to CQL in isolation; CNL was never audited. CQL's L5/H4/H1/H2 compliance is therefore only as strong as CNL's, which is unverified. The content hash that R23 uses to version-pin CNL is written as a literal placeholder `<...>`, so the pin is itself an unfilled forward-promise (H6). CQL is not self-contained as §3 claims; it is CNL-contained.

**Suggested follow-up.** Run the full L1-L14/H1-H10 rubric against CNL/1.0 as a prerequisite, treat CQL+CNL as one audit unit, and replace the `<...>` content-hash placeholder with the actual pinned digest before claiming version-binding.

---

#### [critical] §7.4, §23 Appendix B; semantics section is absent

**Gap.** Function/operator TOTALITY is an entire audit dimension never run. Appendix B (§23) gives only signatures, never semantics. No remediation item (R1-R28) defines behavior of `count`/`sum`/`avg`/`min`/`max`/`collect` over an EMPTY group (0? none? error?), `avg` over mixed int/decimal (R23 unifies comparison types but not aggregate return types), `substring` with out-of-range 1-based start or len>length, `age(t)` for a future `t` (negative? error?), `round` rounding mode (half-even vs half-up), `duration_between` sign/ordering, or `concat` on non-string operands. Two model families from one spec produce different results — an H2/H7 totality black hole across the headline function catalog.

**Suggested follow-up.** Add a function-semantics appendix giving a total, deterministic result (including the empty-input and out-of-range case) for every function, with a defined rejection where undefined, and at least one positive+negative example per function.

---

#### [critical] §7.1 line 260, §7.2, §24 Appendix C; not covered by R14

**Gap.** The 'missing field yields none' rule (§7.1 line 260) collides with 'no implicit coercion / no truthiness' (L6) and the SQL-NULL anti-pattern H2 names by name. No remediation item defines what `f.confidence at_least 0.8` evaluates to when `f.confidence` resolves to `none`: false, a `type` error, or none-propagating three-valued logic. R14 fixes comparator ARITY but is silent on the none-OPERAND case. This silently smuggles three-valued logic into every filter and produces silently-wrong row sets.

**Suggested follow-up.** Add a normative rule: a comparison with a `none` operand (other than `is_none`/`is_not_none`/`exists`) is a defined `type` error OR a defined false — pick one, state it once, and give a negative example. Forbid implicit three-valued propagation.

---

#### [major] §4.1, §7.3, §20 group production; R6 + R17 + open-question on group closers

**Gap.** R6 (delete inline boolean form), R17 (labeled `end all`/`end any` group closers with mandatory `nl`), and the single-line embedded `check:` contract (§4.1, §7.3) are mutually inconsistent as written. After R6 deletes `bool-expr`, the embedded `check:`/`where`/`assert_that` forms must use newline-delimited `end any` blocks, but the embedded form is DEFINED as a single boolean expression on one line. R6's 'whitespace inert, write it on one line' escape hatch contradicts R17's grammar, which emits `nl` between the group opener and its first condition. The remediation's own coupled items leave the embedded boolean form without a coherent grammar.

**Suggested follow-up.** Resolve the group-closer open question and the embedded-form grammar TOGETHER: either keep brace groups for the single-line embedded form, or define the labeled-end group production with `ws` (not `nl`) so a one-line embedded `check:` is genuinely grammatical.

---

#### [major] §15 line 738 (R25), §16.2, §17 line 798

**Gap.** R25 asserts 'results are byte-deterministic' but `now`/`today`/`age(t)`/`as recorded now`/`at now` evaluate to wall-clock at execution, so the same query yields different bytes on each run, and §16.2's 'self-check by text->AST->text round-trip' is unverifiable for any time-bearing query. The evaluation instant is never declared as a required input to a result's canonical identity. R25's determinism claim is conditional on a pinned instant the spec never pins.

**Suggested follow-up.** Make the evaluation instant an explicit, declared input that is part of a result's canonical identity; state that determinism/round-trip claims hold only relative to a fixed instant, and require time-bearing queries to be reproducible only against a supplied `as_of`/`evaluation_instant`.

---

#### [major] §7.4 line 313, §23, §18.3 (R26)

**Gap.** `exists_path(a,b,"type")` is an unbounded transitive-reachability graph search callable INSIDE a per-row `filter`, i.e. nested unbounded work. R26 bounds `matches` regex and `follow`-chain traversal depth, but its enumerated limits do not name `exists_path`/`degree`/`resolve` graph functions — a residual billion-laughs/DoS class (H3/H8) the remediation's own limit enumeration misses.

**Suggested follow-up.** Extend R26's mandatory limits to cover graph-function expansion (path length and nodes visited per `exists_path`/`degree` call) and state that `exists_path` evaluation is bounded and terminating.

---

#### [major] §13, §19.12; not covered by R25

**Gap.** `derive` produces canonical-eligible records that another `derive` can read, but no remediation item defines derivation-recursion termination or a fixpoint/stratification guarantee. R25 fixes only intra-module statement order. The §19.12 `symmetric_sibling` rule derives `sibling_of` records that could re-trigger the same rule. CQL's headline reasoning primitive has no termination guarantee (H3) and order-of-derivation can change the knowledge set (L12).

**Suggested follow-up.** Specify whether `derive` is single-pass or fixpoint; if fixpoint, mandate stratification/decidability (Datalog-style) and a termination bound; if single-pass, state that explicitly and forbid implicit re-derivation.

---

#### [major] §13 line 669, §16.2; interaction of R9/R10/R12/R27

**Gap.** `derivation.query` stores 'the text of this derive statement' as round-trippable provenance, but the remediation never pins whether it stores AUTHOR surface text or CANONICAL text. R9 fully-qualifies paths and R27 normalizes defaults INTO the AST, so re-parsing stored surface text and re-canonicalizing yields a different AST than the original — breaking the §16.2/H4 round-trip identity in the headline provenance feature. R10/R12 interpolation resolution diverges stored text from re-parseable text further.

**Suggested follow-up.** Pin `derivation.query` to the CANONICAL serialization (text or AST) of the derive statement and state that round-trip identity is defined over that canonical form, with an example showing stored == re-canonicalized.

---

#### [minor] §4.4, §4.5, §15 (R25); §8.2 line 377

**Gap.** R25 makes a single MODULE atomic ('every mutation commits or none') but a module MAY target multiple bases via `into @base:A` / `into @base:B`, and cross-base WRITE atomicity (two-phase commit vs per-base commit) is undefined. Federated READS are specified (line 377) but federated writes' transaction boundary is a hole R25's single-base framing does not fill (H2).

**Suggested follow-up.** State whether a module spanning multiple `into` bases commits atomically across bases or per-base, and define the failure semantics when one base commits and another rejects.

---

#### [minor] §5.4 line 173, §14.2, §7.3; not covered by R21

**Gap.** The ambient `self` variable (bound by the host, not introduced by `as`) is a toolchain-inferred, non-local binding (L7/L9) and a sigil-less identifier that was never locally declared, violating the sigil-distinct-namespace / local-checkability rules. No remediation item addresses how `self` enters scope, whether it is in scope in a given position, or reconciles it with R21's context-free reserved-name rule. The model must infer `self`'s binding from the host context it cannot see.

**Suggested follow-up.** Reify `self` as an explicit, locally-visible binding introduced by the embedded/rule context (e.g. a mandatory `match <kind> as self` already present in §14.2) and state that outside such a context `self` is a `binding` error.

---

#### [minor] §17 (R26), §19 worked examples; H7

**Gap.** H7 demands a both-polarity example corpus, and R26 creates a closed catalog of ~13 stable error codes, but the remediation only scatters a handful of negative examples (R10/R11/R16/R28). There is no requirement that EVERY enumerated error code has a confirmed-rejected negative example, so most codes ship with zero conforming negatives — a reference validator built from the spec cannot be regression-tested against the catalog.

**Suggested follow-up.** Mandate at least one negative example per error code in R26's catalog, each annotated with the code it triggers, and confirm each is rejected by the rules as written.

---

#### [minor] §7.2, §7.4 (string functions), §16.2 (R23); H4

**Gap.** `matches` regex (even bounded to RE2 by R26) and `string` content are still NFC-normalized per R23, but no item defines whether regex matching, `contains`/`starts_with`/`ends_with`, equality, and case functions (`lower`/`upper`) operate on NFC-normalized code points or raw bytes, nor pins Unicode case-folding locale. Two implementations diverge on string comparison of equivalent-but-differently-normalized or locale-sensitive text (H4/H2) even after R23 pins document-level NFC.

**Suggested follow-up.** State that all string operations (equality, substring/prefix/suffix, regex, case-folding) operate on NFC-normalized code points with a pinned locale-independent (e.g. simple Unicode default) case-fold.

---

### Dimensions not yet covered

- Function/operator semantic totality (empty-input, out-of-range, rounding mode, mixed-type aggregation) — only signatures specified, never semantics
- None-operand / three-valued-logic semantics in comparisons (missing-field-yields-none vs no-coercion/no-truthiness)
- Reproducibility/determinism under wall-clock evaluation (now/today/age) — asserted byte-determinism is unverifiable for time-bearing queries
- Derivation recursion: fixpoint vs single-pass, stratification, termination of the `derive` reasoning primitive
- Cross-document soundness audit: CNL/1.0 itself was never run through the rubric, yet it is the authoritative source for literals, canonicalization, and the local-id class
- Cross-base / federated WRITE atomicity and failure semantics (only single-base module atomicity and federated reads are specified)
- Provenance round-trip integrity: whether `derivation.query` stores surface vs canonical text, and whether it survives AST normalization
- Unicode/locale semantics of string operations (regex, case-folding, prefix/suffix, equality) beyond document-level NFC pinning
- Resource-bounding of graph functions (exists_path/degree/resolve) called per-row inside filters — outside R26's enumerated limits
- Complete both-polarity example corpus mapped one-to-one to the closed error-code catalog (H7 vs R26)
- Ambient `self` binding as a non-local, toolchain-inferred, sigil-less identifier (L7/L9) untouched by the reserved-name fix

