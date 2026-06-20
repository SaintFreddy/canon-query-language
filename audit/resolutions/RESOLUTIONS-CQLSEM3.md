# RESOLUTIONS — CQL/1.1 Semantic Audit 3 (cql_semaudit3.json)

Resolves all **19** verified CQL/1.1 SEMANTIC findings (0 critical, 12 major, 7 minor) in
`raw2/cql_semaudit3.json`. Every fix is a semantic correction applied in place to
`canon-query-language-spec-v1.1.md` (the assembled spec — the single authored surface); two
findings (S2-T4 `convert`, S6-1 `derivation.rule`) additionally required minimal **cross-spec**
corrections to `canon-notation-language-spec-v1.1.md` so the two languages agree. The
`build/cql/part-NN.md` fragments and the `build/cql/verify/` grammar/corpus artifacts are a stale
build snapshot owned by the assembly step and are **not** edited here (paralleling
RESOLUTIONS-CQLSEM1/2).

**Grammar status: mechanically re-verified conflict-free.** Two findings touched the grammar:
S5-CQL-01 added `direction` (the closed `outgoing | incoming | either` enum) as an `operand`
alternative so `degree`'s second argument has a production; S6-1 changed `using-rule` from
`sym-lit` to `string`. Both changes were loaded into Lark under `parser='lalr'` (the same LALR(1)
discipline §20.11 promises): **zero** shift/reduce or reduce/reduce conflicts, before and after.
Spot-parses confirmed `degree(e, outgoing)`, `$min equals f.core.confidence` (param left operand),
`using rule ""` / `using rule "prose"`, and the slotless `@fact:static-id` (which **parses**, so its
new code is a static post-parse check, not a parse rejection) all behave as the prose states.
**Every example remains parse-valid** — the only example-block token changes were `using rule
sym(…)` → `using rule "…"` (a `string` is a CLC terminal in the same operand slot), the `§13.9`
slotless example's annotation, and the `§13.9` author-forbidden `rule: sym(hand_set)` →
`rule: "hand-set rule"` (a negative example, type-aligned to the new string type).

Code-fence parity intact: **274** fences in CQL (even), **132** in CNL (even). Field / code /
keyword names are written in plain text in prose throughout, per the hardening convention. Section
numbers below reference the spec **as audited**; where an edit shifted later line numbers, the rule
is pinned by section + anchor phrase.

---

## CLUSTER A — Produce-id + supersession ownership

### S1-01 — new static code `syntax.produce_id_no_slot` for a slotless produce-id

**Defect:** The §13.5 "produce-id MUST carry ≥1 `{path}` slot" MUST had no error code and was
mis-attributed to `duplicate.produce_id_collision`, which fires only over a **multi-row** source —
so a slotless id over a 0-row or 1-row source was silently accepted (an unenforceable MUST + a
totality gap).

**Fix (adopted the finding's static-code route):** Added a dedicated enumerated code
`syntax.produce_id_no_slot` at the **syntax** rank, fired as a **static post-parse check**
(the grammar `id-template = id-seg , { id-seg }` admits a slotless id, so the violation is
decidable only after parse) **independent of source cardinality** — it catches the 0-row, 1-row,
and multi-row cases alike, distinct from `duplicate.produce_id_collision` (which requires two source
rows resolving to one id). This mirrors the existing `binding.empty_read_binding`
grammar-admits/static-rule-forbids precedent.

**New §17.2 catalog text (syntax-adjacent produced-id block):**
> `syntax.produce_id_no_slot` — a `produce` whose `id-template` carries **zero** `{<path>}` slots
> (a fully-static produced id, e.g. `@fact:static-id`), violating the §13.5 MUST-have-≥1-slot rule.
> Detected by a **static post-parse check** (the grammar admits a slotless `id-template`, so the
> violation is decidable only after parse, never at parse), fired **independent of source
> cardinality** so it catches the 0-row, 1-row, and multi-row cases alike. Distinct from
> `duplicate.produce_id_collision` (which fires only when two source rows resolve to one id,
> requiring a multi-row source).

**Sites edited:** §13.5 (the MUST sentence now names the static code as the enforcement and
explains the grammar-admits/static-forbids pattern); §13.6 (the duplicate-guard paragraph: a
slotless id is rejected earlier by the static check, not reached by the collision guard); §13.9
example (relabeled `# duplicate.produce_id_collision …` → `# syntax.produce_id_no_slot …`, with the
note that it fires regardless of source cardinality); §17.2 (new entry, split into a two-bullet
"syntax-adjacent produced-id" block with `produced_id.invalid`); §17.1 rider (`produce_id_no_slot`
rides at `syntax`); §19.25 table (new row: `produce @fact:static-id`).

### S1-02 — deferred predecessor-marking owned by `transition … to canonical`; §10.4 by/at/reason de-contradicted

**Defect:** When a supersede's successor `S` enters a reviewing state, §10.4 defers the
predecessor's superseded-marking to the later `transition … to canonical`, but the §11.2 transition
semantics described **only** the effect on the transitioned record — no statement owned the cascade
onto `S`'s predecessors. And §10.4 self-contradicted on the stamp: it said the supersede's own
`by/at/reason` "populate every appended predecessor transition," then said the deferred
`superseded_at` is the *canonical-arrival* instant (the later transition's `at`, not the supersede's).

**Fix:** Stated **once**, in the §10.4 by/at/reason bullet (rewritten into the two cases): in the
deferred (reviewing-successor) case the appended predecessor transition's `at:` **and**
`status.superseded_at` are the **canonical-arrival instant** (the `at` of the `transition … to
canonical`, CNL §12.4) — **not** the original supersede's `at` — while its `by:` and `reason:` are
**carried from the original supersede** statement. Removed the absolute "the same by / at / reason
populate every appended transition" so it no longer contradicts the canonical-arrival override.
Added a §11.2 bullet ("Deferred supersession cascade") stating that `transition … to canonical`
**fires the CNL §12.4 predecessor-marking obligation** for every predecessor `P` in
`S.status.supersedes` (state → superseded, `superseded_by` gains `S`, `superseded_at` = this
transition's `at`, the lifecycle append where `P` carries a `lifecycle`; `by`/`reason` carried from
the original supersede). A `transition` of a record with no `supersedes` set has no cascade.

**Sites edited:** §10.4 (by/at/reason bullet → two explicit cases, the deferred case sourcing
`at`/`superseded_at` from the canonical-arrival transition and `by`/`reason` from the supersede);
§11.2 (new deferred-cascade semantics bullet, the §11.2 owning statement). §19.14 prose was already
consistent (predecessor stays canonical until `@fact:residence-marina` reaches canonical, then
`superseded_at` = that canonical-arrival instant) and is unchanged.

---

## CLUSTER B — Function / comparison totality

### S2-T1 + S2-T5(2) — a `none` order-by key sorts in one defined position (last asc / first desc)

**Defect:** §15.2 defined the order-by comparison only for in-domain values; a `none`-resolving key
(a missing optional field, or a `none` aggregate over an empty/all-`none` group) had no defined
sort position — a totality + byte-determinism gap. An `order by` key is not a comparator atom, so
the §7.5 `none_operand` rule did not rescue it.

**Fix:** Added a closed sub-rule to §15.2 rule 1: a `none`-resolving order-by key is **never** an
error and sorts in **one** defined position — **after** every present value under `ascending` and
**before** every present value under `descending` (`none` is the maximal/last position); ties among
multiple `none` keys fall through to the next authored key, then to the rule-2 lexicographic
tie-break. This makes each per-key comparator a total order, preserving transitivity and the §15.3
byte-determinism. Referenced from §8.5 (the `order by` bullet) alongside the existing group-by
`none`-partition rule.

**Sites edited:** §15.2 rule 1 (new "`none`-resolving order-by key" sub-rule); §8.5 (`order by`
bullet cross-references it: none sorts last asc / first desc).

### S2-T2 — `min`/`max` over a mixed `{date, ts}` group is a defined type error (no mixed temporal domain)

**Defect:** Both §7.4.2 and §23.1 admitted a `{date, ts}` mix to `min`/`max` but pinned a return
type only for the `int`/`dec` mix — a `{date, ts}` min/max had an undefined result type (date or
ts?), hence byte-distinct, seal-distinct results across processors.

**Fix (adopted the finding's "defined type error" option):** For **aggregation**, `date` and `ts`
are **separate** ordered domains (not a shared `{date,ts}` domain): a mixed `{date, ts}` group is a
`type.function_type` error — **no** mixed-temporal `min`/`max`, therefore **no** ambiguous result
type. A pure-`date` group returns a `date`; a pure-`ts` group returns a `ts`. (This is narrower than
the §7.2 comparator domain, where date↔ts cross-compare via widening; aggregation does not widen.)

**Sites edited:** §7.4.2 (the min/max ordered-domain note); §23.1 (the `min`/`max` table rows +
the prose below); §23.3 (B.3 common-type paragraph, temporal aggregation domains are separate).

### S2-T3 — the one `date`→`ts` widening rule extended to write/materialization positions

**Defect:** §6.5 widened `date`→`T00:00:00Z` only "for comparison"; it was silent on the
**write** position. So a mutation `at`-clause written as `date(…)` / `today` stored into a
`ts`-typed governance field (`status.superseded_at`, `transition.at`, `provenance.at`) had no
defined conversion — a type-mismatched `date` in a `ts` slot, load-bearing for the
strictly-increasing-`at:` invariant and transaction-time travel.

**Fix:** Stated the **one** widening rule once in §6.5: the same `date`→`T00:00:00Z`-UTC widening
applies at **every** position where a `date`-valued instant meets a `ts`-typed slot — comparison
**and** materialization. A mutation `at`-clause written as a `date` materializes as its
`T00:00:00Z` UTC `ts`, so the stored governance instant is always a well-typed `ts` (no implicit
narrowing the other way). Referenced from the mutation sites.

**Sites edited:** §6.5 (new "The one `date`→`ts` widening rule" paragraph); §10.4 (the
`S`-canonical case notes the `ts`-typed materialization + the widening pointer); §11.2 (the
transition-append bullet notes `transition.at` widening). §13.4 `provenance.at` is `E` (a `ts`
already), referenced by the §6.5 rule.

### S2-T4 — CQL has NO `convert`; "CQL performs no type conversion" pinned; cross-spec reconciled

**Defect:** CQL §3.0 echoed CNL that `convert(value to int|dec)` is "invocable in CQL," but CQL's
closed function catalog (§7.4, §23) has no `convert`, no grammar production, and no reserved word —
the operation had no CQL surface and no defined CQL meaning.

**Fix (adopted the finding's delete-the-CQL-surface option):** Deleted the CQL `convert` clause and
pinned **"CQL performs no type conversion"**: no `convert` (nor any type-changing operation) in the
CQL catalog; CQL never coerces `int`↔`dec` (or any type) — comparison across an `int`/`dec` mix is
**type-aware**, neither operand rewritten. Reconciled the two CNL claims (which still asserted
convert is CQL-invocable, now false) so the specs agree: convert is a **CNL-internal** schema-relation
definition, **not** a `.canon` literal and **not** a CQL operation.

**Sites edited:** CQL §3.0 (numeric-model bullet, line 111: convert clause removed, no-conversion
pinned). CNL §4.2.3 (the Conversion paragraph: "invocable only in CQL expression position" →
"a CNL-internal definition … not a CQL query operation"); CNL §16.5 (`CNL-SCHEMA-NUMERIC-CONVERT`
table note: "CQL-invocable only" → "not a CQL operation; CQL exposes no convert").

### S2-T5(1) — a `none` aggregate result in `having` is an ordinary `none` operand

**Defect:** A `having avg(…) at_least dec(0.5)` over a group whose `avg` is `none` was unreconciled:
error (`none_operand`) or silent filter (which §7.5 forbids)?

**Fix:** Confirmed (a clarification of already-determinate text): a `none`-valued aggregate result is
an **ordinary `none` operand** under §7.5 — such a `having` comparison is `type.none_operand`, not a
silently-dropped partition. Showed the guard idiom once
(`having all avg(…) is_not_none avg(…) at_least dec(0.5) end all`). Noted the contrast: in an
`order by` position a `none` aggregate is **not** an operand and never errors (it sorts per S2-T1).

**Sites edited:** §7.5 (the binary-comparator none bullet: aggregate-`none` is an ordinary operand,
guard idiom, order-by contrast); §8.5 (the `having` bullet: same rule + guard).

### S2-T6 — `exists_path` / `degree` over undirected relations traversed symmetrically

**Defect:** The graph functions never mentioned `core.content.directed`, while `follow … either`
makes a `directed: bool(false)` relation symmetric — so `exists_path`/`degree` over an undirected
edge were undefined (a totality gap in two of three "total, deterministic" graph functions).

**Fix:** Added an explicit undirected-edge rule to both, keyed off `directed`, mirroring §8.3:
- `exists_path`: a `directed: bool(true)` edge is traversable only `from`→`to`; a
  `directed: bool(false)` edge in **both** directions. (An undirected `a—b` does **not** make
  `exists_path(a, a, t)` true — a single edge is not a length-≥1 cycle.)
- `degree`: a `directed: bool(true)` edge contributes to `outgoing` at its `from` and `incoming` at
  its `to`; a `directed: bool(false)` edge contributes to **both** at **each** endpoint. Under
  `dir = either` each incident edge counts **exactly once** (the de-duplicated incident-edge set),
  so one undirected edge adds **1** to `degree(node, either)`, not 2. Self-loop case stated.

**Sites edited:** §7.6 (`exists_path` and `degree` bullets); §23.2 (both table rows).

---

## CLUSTER C — Error codes

### S3-CODES-01 — total ordering for validate diagnostics: `(record-id, field-path, code)` lexicographic

**Defect:** §15.1 ordered the validate diagnostics list "by the §17.1 precedence chain first," but
the §17.1 chain ranks only the eleven CQL input-malformation classes — it does **not** rank the
CNL §16 integrity codes that make up almost every check finding, so the primary key was undefined
for the dominant case (an incoherent, non-total ordering claim).

**Fix:** Dropped the "§17.1 precedence chain first" clause for validate diagnostics and defined a
rule **total** over the mixed CNL/CQL code family: ascending **lexicographic order of the triple
`(record-id, field-path, code)`** over each diagnostic's `location` and `code`, with the §15.2
canonical-serialization tie-break as a guaranteed-total final fallback. Stated once in §14.3 and
referenced from §15.1.

**Sites edited:** §15.1 (the validate-result bullet rewritten: the §17.1 chain does not order these
base-integrity codes; the list is ordered by the §14.3 total order); §14.3 (new "The total
diagnostic order" paragraph defining the `(record-id, field-path, code)` lexicographic rule).

### S3-CODES-02 — new static code `binding.having_without_group_by`

**Defect:** "having without group by" was mapped to `syntax.unexpected_token`, but the §20.4 grammar
admits `[ groupby-clause ]` and `[ having-clause ]` as independent bracketed-optionals — so a
`having` with no `group by` **parses** and `syntax.unexpected_token`'s trigger (out-of-position /
out-of-order / duplicated token) is not met. A static co-occurrence rule mis-assigned to a code
whose own trigger it does not satisfy.

**Fix (adopted the finding's option a):** Added `binding.having_without_group_by` to the §17.2
`binding` class (rank 4), defined-trigger "a `having` clause with no preceding `group by` in the
same `read`," decided after parse exactly like `binding.empty_read_binding`. Re-pointed §8.1 and
§8.5 to it.

**New §17.2 catalog text (binding class):**
> `binding.having_without_group_by` — a `read` carrying a `having` clause with **no** preceding
> `group by` in the same `read` (§8.1, §8.5). The §20.4 grammar lists `[ groupby-clause ]` and
> `[ having-clause ]` as **independent** bracketed-optionals in canonical order, so a `having` with
> no `group by` **parses** — the violation is a **static co-occurrence** rule, not a parse failure,
> decided after parse exactly like `binding.empty_read_binding`. (It is **not**
> `syntax.unexpected_token`, whose trigger is not met here.)

**Sites edited:** §8.1 (grammar comment: REQUIRES group by — else `binding.having_without_group_by`);
§8.5 (`having` bullet re-pointed); §17.2 (new entry after `binding.group_by_missing`); §17.1 rider
(`having_without_group_by` rides at `binding`); §19.25 table (new row).

### S3-CODES-04 — name the specific `limit_exceeded` sub-code at every graph/traversal breach site

**Defect:** Several breach sites in §7.6 said only "limit_exceeded (§18.3)" without the sub-code, and
cited the security narrative (§18.3) rather than the authoritative code catalog (§17.3), weakening
the one-trigger-to-one-code mapping.

**Fix:** Named the exact sub-code and cited §17.3 at each site: `exists_path` →
`limit_exceeded.exists_path (§17.3)`; `degree` → `limit_exceeded.degree (§17.3)`; the shared budget
→ `limit_exceeded.nodes_visited (§17.3)`; the §8.3 traversal bounds → `limit_exceeded.follow_depth`
/ `limit_exceeded.nodes_visited (§17.3)`. §18.3 remains the security narrative; code citations route
to §17.3.

**Sites edited:** §7.6 (`exists_path`, `degree`, shared-budget bullets); §8.3 (traversal-bound
sentence). The §23.2 table already named the sub-codes (unchanged except the symmetry additions).

---

## CLUSTER D — Cross-refs / counts

### S4-CQL-01 — §19.25 negative-example table: two missing input-malformation rows added; count corrected

**Defect:** The table omitted `type.function_arity` and `type.parameter_regex` (both real
input-malformation codes the corpus obligation covers), and the closing "the **one** §17.2 code with
no query-text row is `governance.contradiction`" was therefore false (three lacked rows).

**Fix:** Added two rows: `type.function_arity` (rejected surface `count(f, f)` / `degree(@entity:freddy)`)
and `type.parameter_regex` (`f.core.assertion matches $re` with `$re` bound to `"(?i)abc"`). With the
two added (plus rows for the two new codes of this audit), the closing "the one …
`governance.contradiction`" sentence is now **exactly true** — mechanically cross-checked: diffing
the §17.2 catalog codes against the §19.25 table codes leaves `governance.contradiction` as the sole
catalog code without a query-text row, and no table code is absent from the catalog.

**Sites edited:** §19.25 table (two new rows). Closing sentence now accurate as written (no edit
needed once the rows exist).

### S4-CQL-02 — two `derivation.query` cross-refs §13.5 → §13.8

**Defect:** §13 intro (line 1481) and the §13.4 bullet (line 1556) cited §13.5 for the
stored-`derivation.query` rule, which is defined in §13.8 (§13.5 is id-templating/interpolation).

**Fix:** Changed both cites to §13.8. The §13.5 cites that point to the value-resolution/interpolation
rule are correct and untouched.

**Sites edited:** §13 chapter intro (the stored-`derivation.query` sentence); §13.4 (the
`derivation.query` materialization bullet).

### S4-CQL-03 — §14.2 "the full degenerate-case set of §10.6" recharacterized

**Defect:** §14.2 claimed the `supersession` check "detects the full degenerate-case set of §10.6 —
cycles, orphans, missing targets, forks, and self-supersession," but §10.6's five members are
self-supersession, duplicate predecessors, already-superseded, fork, cycle; "orphans" and "missing
targets" are validate-time stored-state conditions, not §10.6 members.

**Fix:** Reworded to list §10.6's five members accurately and distinguish the two validate-time
stored-graph degeneracies (orphans, missing successor→predecessor targets) as additions, dropping
the false "full degenerate-case set of §10.6" identity claim.

**Sites edited:** §14.2 (the paragraph after the check table).

---

## CLUSTER E — Direction operand + optional-clause AST

### S5-CQL-01 — `direction` is a closed operand with its own production; bad direction is `type.function_type`

**Defect:** `degree`'s `dir` argument occupied a generic `operand` slot, but `outgoing`/`incoming`/
`either` were a closed enum **only** inside `follow-step` — there was no `operand` production for a
direction bareword, so `degree(@entity:freddy, outgoing)` had no production, and "a syntax error at
the enum slot" / "reuses the §8 enum" was not realizable.

**Fix:** Defined `direction = "outgoing" | "incoming" | "either"` once in §20.2 as its own
**operand alternative** (`operand … | direction`), so the generic function-call production parses
`degree`'s second argument; the three words are reserved barewords, FIRST-disjoint from every other
operand alternative (LALR-verified). A non-direction value in `degree`'s `dir` slot (or a `direction`
operand anywhere else) is a static **`type.function_type`** error — **not** a "syntax error at an
enum slot." Replaced the non-realizable classification at every site.

**Sites edited:** §7.1 (operand EBNF: `| direction` added with a confining note); §7.4.3 (the
"reuses the §8 enum; any other value is a syntax error at the enum slot" sentence replaced by the
"The `direction` operand of `degree`" paragraph: closed operand category, bad value →
`type.function_type`); §7.6 / §23.2 (`degree` description and table: "the §8 direction enum" → "the
closed `direction` operand of §7.4.3"); §20.2 (the `direction` production hoisted here, marked an
`operand` alternative); §20.4 (the `follow-step` `direction` definition replaced by a pointer to
§20.2); §20.11 (function-call bullet: the `direction` operand keeps the grammar conflict-free, no
dedicated enum-slot production).

### S5-CQL-02 — genuinely-optional clauses: absence is one defined "clause not present" meaning, not an inferred value

**Defect:** §20.11's "no optional bracket carries inferred meaning" was false for `reason`, `where`,
and the `follow … as <edge>` binder — each stores its absence as a distinct AST state, and §20.11
wrongly listed `where` as "resolved required-xor-forbidden."

**Fix:** Reconciled the §20.11 final bullet into **three** closed categories so the claim is true:
(1) resolved required-xor-forbidden (`%at`, read binding multiplicity), (2) normalized to an explicit
AST value (`view`/`valid_at`/`recorded_at`/`return`), and (3) **genuinely optional, with absence
stored as an explicit "clause not present" marker** — `[ reason-clause ]`, `[ "where" … ]`, and the
`[ "as" <variable> ]` edge binder. In category 3 the AST stores the node as **absent** (matching
§16.1 / §14.4 `"reason"|"where"|"edge": … | absent`), and absence is **one defined meaning** ("the
clause was not written"), **not** an inferred value or hidden default — the present/absent surfaces
are legitimately two statements with distinct, fully-specified meanings. Dropped `where` from the
"resolved required-xor-forbidden" list (it is category 3). The §20.11 universal is rescoped to "no
optional bracket carries an *inferred value*," which is now true.

**Sites edited:** §20.11 (the final "No optional terminal" bullet rewritten into the three
categories). The §16.1 / §14.4 ASTs already stored these nodes as `| absent` (unchanged, now
consistent with the corrected §20.11 claim).

---

## CLUSTER F — Cross-spec

### S6-1 — `derivation.rule` is a STRING: CQL `using rule` now takes a quoted string (CNL authoritative)

**Defect:** CQL materialized `core.provenance.derivation.rule` from `using rule sym(…)` (always a
present `sym`, floored at `sym(none)`), but CNL/1.1 — the authoritative home of the field (CNL §11.3)
— declares it a **`string`** (0..1 omit-only), a free-text prose description, and rejects a `sym(…)`
with `CNL-SCHEMA-TYPE`. Two coupled conflicts: a TYPE conflict (CQL's `sym` in a string field) and a
CARDINALITY conflict (CQL never produced the ABSENT case CNL treats as canonical). A conformant CQL
`derive` produced records the companion CNL spec rejects.

**Fix (CNL authoritative; CQL fixed to consume it):** The CQL `using rule` clause now takes a
**quoted string** (the CNL `string` type) — a free-text prose description. It stays mandatory and
explicit (DEC-3, nothing optional): when no rule is stated it is written `using rule ""` (the empty
string). The materialized `derivation.rule` honors the CNL **omit-only** cardinality: a **non-empty**
`using rule "…"` materializes the present `string`; the **empty** `using rule ""` materializes
`derivation.rule` as **ABSENT** (the field omitted) — so CQL reaches the one canonical CNL spelling
for an unstated rule and emits only a `string` (or ABSENT), never a `sym(…)`. The grammar
`using-rule = "using" , ws , "rule" , ws , string , nl` and the AST `"rule": <string> | absent`
follow. (Grammar LALR-reverified conflict-free; examples re-parsed.)

**Sites edited:** §13.2 grammar (`sym-lit` → `string` + a clause-type paragraph); §13.2 worked
example (`using rule sym(sibling_symmetry)` → a prose string); §13.1(a) (`using rule "…"` opaque
prose label); §13.4 (the `derivation.rule` materialization bullet: non-empty → present `string`,
empty `""` → ABSENT); §13.7 (the `using rule` paragraph: quoted-string type, omit-only materialization,
CNL never sees a `sym`); §13.8 AST (`"rule": "sym:…"` → `<string> | absent`); §13.9 examples (three
`using rule sym(none)` → `using rule ""`; the author-forbidden example `rule: sym(hand_set)` →
`rule: "hand-set rule"`); §16.2 AST (`"rule": "sym:…"` → `<string> | absent`); §16.4 canonical-text
note; §19.x derive example (`using rule sym(symmetric_sibling)` → a prose string); §20.8 grammar
(`sym-lit` → `string`); §20.8 prose; the §22 derive quick-ref. No CNL edit needed (CNL §11.3 already
authoritative).

### S6-2 — deleted the self-contradictory §5.3 "a parameter MUST NOT be a comparison left operand"

**Defect:** §5.3 stated with RFC-2119 force "A parameter **MUST NOT** be a comparison **left**
operand," directly contradicting its own parenthetical and §7.1 (`left-operand = path | function-call
| parameter`), the §16.1 AST, §18.1, and the grammar (`left_operand` admits `PARAMETER`) — an
unenforceable MUST NOT with no §17 code, that a model reading §5.3 in isolation would wrongly imitate
to reject `$min equals f.core.x`.

**Fix:** Deleted the false MUST NOT. §5.3 now reads "A parameter **MAY** be a comparison **left**
operand — the left operand is restricted to `path` / `function-call` / `parameter` (§7.1), so a
literal and a reference are excluded but a parameter **is** admitted on the left (e.g.
`$min equals f.core.x`) — and **MUST NOT** be the declared evaluation instant `E`." Aligns §5.3 with
§7.1 / §16.1 / §18.1 / §20. (Grammar already admitted `PARAMETER` in `left_operand`; re-parse of
`$min equals f.core.confidence` confirmed.)

**Sites edited:** §5.3 (the parameter-position paragraph).

---

## Cross-cutting verification performed

- **Grammar (mechanical, LALR(1)):** The two grammar-touching changes — `operand … | direction`
  (S5-CQL-01) and `using-rule … string` (S6-1) — were loaded into Lark under `parser='lalr'`
  alongside the original: **zero** shift/reduce or reduce/reduce conflicts in both. Spot-parses
  confirmed `degree(e, outgoing)`, `$min equals f.core.confidence`, `using rule ""`,
  `using rule "prose"`, and the slotless `@fact:static-id` (parses → its code is a static post-parse
  check) all behave as the prose states.
- **New codes present and consistent at every site:** `syntax.produce_id_no_slot` (7 sites: §13.5,
  §13.6, §13.9 example, §17.2, §17.1 rider, §19.25), `binding.having_without_group_by` (5 sites:
  §8.1, §8.5, §17.2, §17.1 rider, §19.25).
- **§19.25 obligation re-discharged:** mechanical diff of §17.2 catalog codes vs §19.25 table codes
  → the **only** catalog code without a query-text row is `governance.contradiction` (the closing
  "the one" sentence is now exactly true); **no** table code is absent from the catalog.
- **`grep` confirms zero remaining:** `using rule sym(` (all → `using rule "…"` / `""`),
  `"rule": "sym…"` AST, `convert(` in CQL except the "no convert" pin, `limit_exceeded (§18.3)`
  code-at-trigger-site citations, "the §8 direction enum" / "syntax error at the enum slot" for
  `degree`, and the §5.3 "MUST NOT … left" clause.
- **Code-fence parity intact:** CQL **274** (even), CNL **132** (even). Every touched example block
  is parse-valid (only `using rule` string changes, annotation relabels, and the type-aligned
  `rule: "…"` negative example changed parse-relevant tokens, all re-parsed).
- **Cross-spec coherence:** `convert` (S2-T4) and `derivation.rule` (S6-1) now agree across CQL and
  CNL — CNL is authoritative for both fields and CQL consumes them by the corrected reference.

## Out of scope / handed off

- The `build/cql/part-NN.md` pre-assembly fragments and the `build/cql/verify/` grammar
  (`cql.lark`) / corpus artifacts are a stale build snapshot owned by the assembly step; the
  authoritative grammar edits were applied to `canon-query-language-spec-v1.1.md` §20 (and
  LALR-reverified by loading the equivalent change into `cql.lark` in a scratch copy only). A
  subsequent build regenerates those artifacts from the assembled spec.
- CNL/1.1 received only the two minimal cross-spec corrections required by S2-T4 (the `convert`
  CQL-invocability claim, §4.2.3 / §16.5) so the two specs no longer disagree; the
  `derivation.rule` string type (CNL §11.3) was already authoritative and is unchanged.
