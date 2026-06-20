# RESOLUTIONS-XSPEC1 — Cross-spec reconciliation (audit xspec_audit1.json)

Scope: reconcile CNL/1.1 (canon-notation-language-spec-v1.1.md) and CQL/1.1
(canon-query-language-spec-v1.1.md) to ZERO cross-spec findings against the 11
verified findings in spec-hardening/raw2/xspec_audit1.json. Grammars are
mechanically verified; only SEMANTIC / consistency defects are fixed. Every
example stays PARSE-VALID. All field/code names are written in plain text in
prose (no backticks) inside the rule statements below; the spec edits themselves
keep the specs' own markup conventions.

Each cluster states: the resolution decision, the exact replacement rule text,
every site touched, and which spec each edit touches.

Locked decisions consulted (spec-hardening/DECISIONS.md):
- DEC-2 / carried-forward numeric model: int and dec are distinct types with a
  defined cross-type comparison rule; no IEEE-754 round-tripping. This makes
  "delete convert" (Cluster 1) consistent — distinctness plus a comparison
  preorder is the whole numeric story; no conversion operation is required.
- DEC-3: one canonical way; minimize public-surface churn; keep names. The
  resolutions below add no keywords and rename nothing.

Summary of which spec each cluster edits:
- Cluster 1 (X1-CLC-01): CNL only (delete from CNL; CQL already correct).
- Cluster 2 (X1-CLC-02): BOTH (CNL §4.2.3 + CQL §3.0).
- Cluster 3 (X2-GOV-01, X6-1, X6-2): mostly CQL; one optional CNL clarification.
- Cluster 4 (X3-fields-2): CNL only (CQL already authoritative).
- Cluster 5 (X3-fields-1): CQL only (fix three citations).
- Cluster 6 (X4-01): BOTH (CQL adds the ceiling + sub-code; CNL adds a
  cross-reference). Single shared number: 4096.
- Cluster 7 (X2-GOV-03): CQL only (§6.4 effective row).
- Cluster 8 (X4-03): CQL only (§15.1 validate-result bullet defers to §14.3).
- Cluster 9 (X5-01): CNL only (§5 orientation line 520).

---

## CLUSTER 1 — DELETE `convert` from BOTH (X1-CLC-01)

Decision: `convert` is OUT OF SCOPE. CQL §3.0 (line 111) is authoritative and
already states there is no convert operation in CQL. int and dec are distinct
types with NO type-conversion operation; values are authored with the intended
constructor (DEC-2); cross-type ordered comparison uses the numeric preorder
(no conversion). The orphaned CNL definition and its dedicated error code are
removed.

Spec touched: CNL/1.1 only. CQL/1.1 needs no edit (it already disclaims convert,
and that disclaimer is now true). No CQL §3.0 residual convert mention remains to
remove — the grep confirms the only CQL convert mention is the (correct)
disclaimer at line 111, which Cluster 2 rewrites but keeps the no-conversion
clause.

### Site 1.1 — CNL §4.2.3, line 347 (the "Conversion." paragraph) — DELETE

DELETE the entire paragraph at line 347:

> **Conversion.** `convert(value to int)` / `convert(value to dec)` is the **only**
> crossing between the two numeric types: `int → dec` is always exact; `dec → int`
> is defined only for an integral `dec` (zero fractional part) and otherwise is
> `CNL-SCHEMA-NUMERIC-CONVERT` (§16.5 `schema`). `convert` is **defined** here in
> CNL but is **invocable only in CQL expression position**; it never appears as a
> literal in a `.canon` body.

REPLACE with (states distinctness + no-conversion explicitly, so the "only
crossing" claim is retired and the section remains complete):

> **No conversion operation.** `int` and `dec` are **distinct types** with **no
> type-conversion operation** in CNL or CQL: there is no `convert`, no `int → dec`
> widening, and no `dec → int` cast. A value is authored with the intended
> constructor at the literal site — `int(…)` for an integer, `dec(…)` for a
> decimal — and **never** changes type. The **only** cross-type interaction
> between the two numeric types is the cross-type **comparison preorder** (this
> section): comparators and the `min`/`max`/`sum`/`avg` common-type rule compare an
> `int` and a `dec` by numeric value **without** converting either operand (a
> value never changes type). Data-equality across the two types is **always
> false** (this section). There is therefore no exact int↔dec bridge and none is
> needed: the comparison preorder is the whole cross-type story.

### Site 1.2 — CNL §16.5 error catalog, schema class, row 27, line 2611 — RETIRE

The catalog rows are numbered 1..29 within the schema class. Removing the row
entirely would force renumbering rows 28–29 (and any cross-reference to schema
codes by number). To avoid churn (DEC-3, minimize public-surface churn) and avoid
disturbing the mechanically-verified table shape, MARK THE ROW RETIRED rather than
deleting it and renumbering.

REPLACE the row 27 cell at line 2611:

> | 27 | `CNL-SCHEMA-NUMERIC-CONVERT` | err | A `convert(value to int)` on a
> non-integral `dec` (a `dec` with a non-zero fractional part); `dec → int` is
> defined only for an integral `dec` (§4.2.3). CQL-invocable only; never appears in
> a `.canon` body. |

WITH (code retained as a reserved-but-retired number so 28/29 keep their
numbers; trigger replaced by an explicit retirement note):

> | 27 | `CNL-SCHEMA-NUMERIC-CONVERT` *(RETIRED)* | — | **Retired in 1.1.** There
> is no `convert` operation in CNL or CQL (§4.2.3 "No conversion operation");
> `int`/`dec` are distinct types with no type-conversion. This code is **never
> raised**; the number is reserved and not reused. |

Note on numbering: rows 28 (`CNL-SCHEMA-PATTERN-NONCANONICAL`) and 29
(`CNL-SCHEMA-KIND-CONVERT`/`KIND-CONFLICT`) keep their existing numbers.

### Site 1.3 — confirm no other CNL/CQL convert residue

The other "convert" occurrences in CNL (lines 19, 198, 581, 1831, 1947, 3771) are
the unrelated English words "convertible / converts / converter / converting" and
the JSON↔YAML round-trip — NONE references the numeric `convert` operation; leave
them untouched. CQL has no `convert` in its grammar (§7.4 line 623 head set, line
626 arity), no entry in the Appendix B function catalog (§23.2, lines 3423–3441),
and only the line-111 disclaimer — confirming the delete direction is internally
consistent on the CQL side with no edit required there for this cluster.

---

## CLUSTER 2 — `int`-before-`dec` is NOT a CQL sort tie-break (X1-CLC-02)

Decision: CQL `collect`/`sort` (and every untotaled sort tie-break) order by
ascending code-point over each element's canonical-JSON serialization (CQL §16.2
case 1, §15.2 rule 2). Under that ordering the tag lead `dec:` (U+0064) sorts
BEFORE `int:` (U+0069) — the OPPOSITE of an int-before-dec rule — and no CQL
construct value-sorts a mixed int/dec multiset retaining both elements. The CNL
int-before-dec numeric tie-break is consumed by CQL ONLY in the ordered
comparators and the min/max/sum/avg common-type rule, NEVER as a sort tie-break.

Specs touched: BOTH — CNL/1.1 §4.2.3 (line 343) and CQL/1.1 §3.0 (line 111).

### Site 2.1 — CNL §4.2.3, line 343 (the "Total order and tie-break." paragraph)

In the paragraph at line 343, REPLACE the sentence:

> The `int`-before-`dec` tie-break is therefore the **shared numeric semantics**
> consumed by CQL `collect`/`sort` (companion spec) and by any sorted projection;
> **within CNL it is exercised by no construct**.

WITH:

> The `int`-before-`dec` tie-break is the canonical ordering for any value-sort of
> a mixed `int`/`dec` multiset that retains both elements; **no construct in
> either language performs such a sort**. Within CNL it is exercised by no
> construct (this section's Scope). The companion CQL language consumes the
> cross-type **comparison preorder** of this section **only** in its ordered
> comparators (`greater_than`/`at_least`/`less_than`/`at_most`) and in its
> `min`/`max`/`sum`/`avg` common-type rule — **never** as a sort tie-break: CQL
> `collect` and CQL's untotaled sort tie-break order elements by ascending
> code-point over each element's **canonical-JSON serialization** (§13.4 rule 4
> tagging; CQL §16.2 case 1, §15.2 rule 2), under which the tag lead `dec:`
> (U+0064) sorts **before** `int:` (U+0069) — so a CQL `collect` over a
> comparison-equal `int(1)` and `dec(1.0)` yields **dec-first**, the opposite of
> this `int`-before-`dec` numeric tie-break. No CQL construct value-sorts a mixed
> `int`/`dec` multiset while retaining both elements (`min`/`max`/`sum`/`avg` over
> a mix returns a single common-type `dec`, not an ordering of two retained
> elements), so the `int`-before-`dec` numeric tie-break is consumed by **no** CQL
> sort.

Leave the rest of line 343 (the per-type total orders, the comparison preorder,
the Scope sentence about `steps`/`lifecycle`, and the document-order example)
UNCHANGED — it is correct. Leave CNL §13.4 rule 3 (line 1657) UNCHANGED: it
already states correctly that "the `int`-before-`dec` tie-break of §4.2.3 applies
only in sorted contexts, which inline lists are not."

### Site 2.2 — CQL §3.0, line 111 (the "numeric model" bullet)

REPLACE the sentence:

> The cross-type numeric comparison preorder and the `int`-before-`dec` sorted
> tie-break are the CLC's (CNL §4.2.3); CQL invokes them but does not redefine
> them.

WITH:

> The cross-type numeric **comparison preorder** is the CLC's (CNL §4.2.3); CQL
> invokes it but does not redefine it, and consumes it **only** in the ordered
> comparators (`greater_than`/`at_least`/`less_than`/`at_most`, §7.2) and in the
> `min`/`max`/`sum`/`avg` common-type rule (§7.4.2) — **not** as a sort tie-break.
> CQL `collect` and every untotaled sort order elements by ascending code-point
> over each element's **canonical-JSON serialization** (§16.2 case 1, §15.2 rule
> 2), under which the tag lead `dec:` sorts **before** `int:`; CQL does **not** use
> the CNL `int`-before-`dec` numeric tie-break to order any result, and no CQL
> construct value-sorts a mixed `int`/`dec` multiset retaining both elements.

KEEP the rest of line 111 UNCHANGED, including "CQL performs **no** type
conversion of its own — there is no `convert` operation in CQL; comparisons are
type-aware (a value never changes type)." That clause is correct and, after
Cluster 1, no longer contradicts CNL.

---

## CLUSTER 3 — FORK = TWO CANONICAL SUPERSEDERS (X2-GOV-01, X6-1, X6-2)

Decision: CNL §12.4.3 is authoritative — a fork is two or more distinct CANONICAL
records superseding the same prior id; a reviewing-state superseder does NOT fork.
CQL is aligned by (a) adding the CANONICAL qualifier everywhere it states the fork
rule, (b) enforcing the at-most-one-canonical-successor invariant at the
canonical-arrival cascade (the deferred path), and (c) softening the
"fork-free by construction at mutation time" claim. CNL gets one optional
clarifying sentence naming the fork-creating mutation.

Specs touched: CQL/1.1 §10.6, §11.2, §14.2, §17.2, §2.1 cheat-sheet (all edited);
CNL/1.1 §12.4.3 (one optional clarifying addition).

### Site 3.1 — CQL §10.6, line 1160 (the "Supersession fork" bullet) — add CANONICAL qualifier

REPLACE the bullet:

> - **Supersession fork.** Every record has **at most one** `superseded_by` (CNL
> §12.4.3, the at-most-one-canonical-successor invariant). A record targeted as a
> predecessor by **two or more distinct** supersessions is a
> `governance.supersession_fork` (§17). Two `canonical` successors cannot both
> replace one predecessor; the conflict is rejected, never silently forked.

WITH:

> - **Supersession fork.** Every record has **at most one** **canonical**
> `superseded_by` (CNL §12.4.3, the at-most-one-canonical-successor invariant). A
> predecessor that would acquire a **second distinct `canonical` superseder** is a
> `governance.supersession_fork` (§17). Multiple **reviewing-state** superseders of
> one predecessor are **permitted** (each records its `supersedes` edge and
> excludes nothing, CNL §12.4.3 / §12.6); the at-most-one check is therefore
> decided at **canonical arrival** — when a reviewing successor is transitioned to
> `canonical` (§11.2), or when a `with`-form successor is already `canonical` at
> execution — not by the mere existence of a second reviewing-state supersede.
> Concretely: the fork is raised iff the predecessor already carries a non-empty
> (canonical) `superseded_by` and a second `canonical` successor targets it. Two
> `canonical` successors cannot both replace one predecessor; the conflict is
> rejected, never silently forked.

### Site 3.2 — CQL §10.6, line 1163 (the "fork-free by construction" summary) — narrow + soften

REPLACE the sentence:

> These five degenerate cases make the supersession graph a **fork-free,
> cycle-free, terminal-respecting DAG**, locally checkable from the predecessor
> set, the successor, and each predecessor's current `status` — no whole-base flow
> simulation is required to decide self-supersession, duplicates, or
> already-superseded (those are one-record-local), and fork/cycle are decided
> against the base's existing `superseded_by` / `supersedes` links.

WITH:

> These five degenerate cases make the supersession graph a **fork-free,
> cycle-free, terminal-respecting DAG**, locally checkable from the predecessor
> set, the successor, and each predecessor's current `status` — no whole-base flow
> simulation is required to decide self-supersession, duplicates, or
> already-superseded (those are one-record-local), and cycle is decided against the
> base's existing `supersedes` links. The **fork** check is decided against each
> predecessor's existing **canonical** `superseded_by` link, and is enforced at
> **canonical arrival** (a `with`-form supersede whose successor is canonical at
> execution, or a reviewing successor's later `transition … to canonical`, §11.2)
> — **not** at the mere creation of a second reviewing-state supersede, which is
> legal (CNL §12.4.3). So the supersession graph is fork-free **once supersession
> reaches canonical**: a reviewing fan-out of competing proposals is admitted, and
> at most one is allowed to win at canonical arrival.

### Site 3.3 — CQL §11.2, line 1288 (the "Deferred supersession cascade" bullet) — add the canonical-arrival fork guard

REPLACE the bullet at line 1288:

> - **Deferred supersession cascade.** When the transitioned record `S` carries a
> non-empty `S.status.supersedes` (i.e. `S` was named as a reviewing-state
> successor by an earlier `supersede`, §10.4), `transition … to canonical` **fires
> the CNL §12.4 predecessor-marking obligation** for **every** predecessor `P` in
> `S.status.supersedes`: `P.status.state` becomes `superseded`,
> `P.status.superseded_by` gains `S`, `P.status.superseded_at` is set to **this
> transition's `at`** (the canonical-arrival instant, widened per §6.5 if a
> `date`), and a `transition { to: superseded, at, by, reason }` is appended to
> `P`'s `status.lifecycle` where `P` carries a `lifecycle` — with `at` the
> canonical-arrival instant and `by` / `reason` **carried from the original
> supersede** statement (§10.4). This is the owning statement for the deferred
> predecessor-marking §10.4 promises. A `transition` of a record with an **empty**
> (or absent) `supersedes` set has **no** cascade — the move affects only the
> transitioned record.

WITH (insert the per-predecessor guard BEFORE the marking, raised before
execution, so the at-most-one-canonical-successor invariant binds at the exact
statement that creates the fork):

> - **Deferred supersession cascade.** When the transitioned record `S` carries a
> non-empty `S.status.supersedes` (i.e. `S` was named as a reviewing-state
> successor by an earlier `supersede`, §10.4), `transition … to canonical` fires
> the CNL §12.4 predecessor-marking obligation for **every** predecessor `P` in
> `S.status.supersedes`. The cascade is **guarded at canonical arrival**, before
> any predecessor is marked, so the move never partially writes: for each `P` in
> `S.status.supersedes`, **before** marking, the engine checks —
>   - if `P` is already in state `superseded`, the transition is rejected with
>     `governance.supersede_already_superseded` (§17.2) — `P` is terminal on the
>     supersession axis;
>   - else if `P.status.superseded_by` is already **non-empty** (`P` already
>     carries a `canonical` superseder), the transition is rejected with
>     `governance.supersession_fork` (§17.2) — this is the second distinct
>     `canonical` superseder the at-most-one-canonical-successor invariant forbids
>     (CNL §12.4.3); the fork is **born here**, at the second successor's canonical
>     arrival, and is raised before execution (not deferred to a later `validate`).
>
>   These canonical-arrival obligations parallel §10.6's supersede-time
>   obligations: §10.6 rejects an **immediate** (`with`-form, already-canonical
>   successor) fork at supersede execution, and §11.2 rejects the **deferred**
>   (reviewing-successor) fork at the successor's canonical arrival — the two
>   paths together enforce the invariant wherever a second canonical superseder can
>   appear. When the guard passes, the cascade marks each `P`: `P.status.state`
>   becomes `superseded`, `P.status.superseded_by` gains `S`,
>   `P.status.superseded_at` is set to **this transition's `at`** (the
>   canonical-arrival instant, widened per §6.5 if a `date`), and a
>   `transition { to: superseded, at, by, reason }` is appended to `P`'s
>   `status.lifecycle` where `P` carries a `lifecycle` — with `at` the
>   canonical-arrival instant and `by` / `reason` **carried from the original
>   supersede** statement (§10.4). This is the owning statement for the deferred
>   predecessor-marking §10.4 promises. A `transition` of a record with an
>   **empty** (or absent) `supersedes` set has **no** cascade — the move affects
>   only the transitioned record.

This closes the X6-1 timing gap: the worked sequence `assert P canonical;
supersede P with new S1 status: proposed; supersede P with new S2 status:
proposed; transition S1 to canonical; transition S2 to canonical` now has a named,
before-execution rejection — the second `transition S2 to canonical` raises
`governance.supersession_fork` (P already canonical-superseded by S1).

### Site 3.4 — CQL §14.2, line 1778 (the `supersession` built-in check row) — add canonical qualifier

In the `supersession` check row, REPLACE the fork clause:

> a **fork** (a record targeted by two or more distinct supersessions, §10.6)

WITH:

> a **fork** (a record targeted by two or more distinct **canonical** superseders,
> i.e. a predecessor carrying more than one `canonical` `superseded_by` link,
> §10.6 / CNL §12.4.3)

KEEP the diagnostic code column for this row unchanged
(`CNL-GOVERNANCE-TRANSITION-ORIGIN` for fork).

### Site 3.5 — CQL §17.2, line 2195 (the `governance.supersession_fork` catalog entry) — add canonical qualifier

REPLACE the entry:

> - `governance.supersession_fork` — a record targeted by two or more distinct
> supersessions (at most one `superseded_by`, §10).

WITH:

> - `governance.supersession_fork` — a predecessor that would acquire a **second
> distinct `canonical` superseder** (at most one `canonical` `superseded_by`, CNL
> §12.4.3; reviewing-state superseders do not fork, §10.6). Raised at canonical
> arrival — at supersede execution for a `with`-form already-canonical successor
> (§10.6), or at the deferred cascade when a reviewing successor reaches canonical
> (§11.2). The within-statement duplicate-predecessor list case also rides this
> code (§10.6).

### Site 3.6 — CQL §2.1 cheat-sheet, line 2820 (the `governance.supersession_fork` quick row) — add canonical qualifier

REPLACE the cheat-sheet row:

> | `governance.supersession_fork` | two supersessions targeting one id | at most
> one `superseded_by` |

WITH:

> | `governance.supersession_fork` | a second **canonical** superseder targeting
> one predecessor (CNL §12.4.3) | at most one **canonical** `superseded_by` |

### Site 3.7 — CNL §12.4.3, line 1507 (the Fork bullet) — OPTIONAL clarifying addition

CNL is authoritative and correct as written. OPTIONALLY append one sentence to the
Fork bullet so CNL names the fork-creating mutation (matching CQL §11.2's
canonical-arrival enforcement):

APPEND to the end of the line-1507 Fork bullet:

> The fork-creating mutation is the **canonical arrival of the second canonical
> superseder** — the supersede execution when the second successor is already
> `canonical`, or the `transition … to canonical` that brings a second
> reviewing-state successor canonical (the companion CQL spec enforces the
> at-most-one-canonical-successor invariant at this instant, before execution); a
> reviewing-state superseder records its `supersedes` edge and contributes no fork
> until (and unless) it reaches `canonical`.

No CNL §16 row 5 (`CNL-GOVERNANCE-TRANSITION-ORIGIN`, line 2623) text change is
required — it already lists "a supersession fork — two `canonical` records
superseding the same prior id" as a trigger; the addition above only clarifies
WHEN the fork is born, consistent with that row.

---

## CLUSTER 4 — `derivation.query` AUTHOR-FORBIDDEN in BOTH (X3-fields-2)

Decision: `derivation.query` is engine-materialized provenance, author-forbidden
in BOTH specs. CQL's stance (§13.4, §17.2) is authoritative and unchanged. CNL is
fixed to forbid hand-authoring it at all (not only "with an into clause"), and the
§11.4 worked example is fixed so it no longer shows a hand-authored
`derivation.query`.

Spec touched: CNL/1.1 only (§11.4, §9.6, plus the §11.4 worked example). CQL/1.1
stays as-is.

### Site 4.1 — CNL §11.4, line 1280 (the "Stored `derivation.query` omits `into`." paragraph)

REPLACE the sentence:

> This field is **engine-materialized** when a derivation is recorded and is
> **author-forbidden** to hand-write with an `into` clause (a stored query carrying
> `into` is a malformed archive).

WITH:

> This field is **engine-materialized only** and **author-forbidden to hand-write
> at all**: `derivation.query` is present **iff** a CQL `derive` produced the
> record (companion CQL spec §13.8), and CNL accepts it **only** as engine-emitted
> stored data, **never** as authored input. A record carrying an **author-supplied**
> `derivation.query` — canonical or not, with or without an `into` clause — is
> rejected (the companion CQL spec raises `governance.author_forbidden_field`;
> within a stand-alone `.canon` archive the field is admitted only as engine
> output). The stored value is additionally the §16.4-canonical text of the live
> CQL `derive` **minus its `into` clause** — so a stored query carrying `into` is a
> malformed archive — but the binding rule is that the field is engine-materialized,
> not merely "without `into`."

### Site 4.2 — CNL §9.6, line 1088 (the procedure `derivation.query` permission sentence)

REPLACE the opening of the line-1088 paragraph:

> A `procedure`'s `provenance` (when `method: sym(derived)`) may carry a
> `derivation.query:` string (§11).

WITH:

> A `procedure`'s `provenance` (when `method: sym(derived)`) may **bear** a
> **engine-materialized** `derivation.query:` string (§11.4) — present iff a CQL
> `derive` produced the record (CQL §13.8) and **never hand-authored**.

KEEP the rest of the line-1088 sentence (the opaque-inert-payload validation
clause — string well-formedness, the payload byte ceiling, the NUL/C0 check, the
no-parse rule, the cql_version/cql_pin obligation) UNCHANGED; it correctly
describes CNL's string-level handling of the field regardless of how it arrived.

### Site 4.3 — CNL §11.4 worked example, line 1270 (`query:` line) — fix the hand-authored query

The worked example at lines 1264–1276 shows an authored `provenance` block whose
`query: "derive fact where subject equals @entity:freddy"` (a) is shown as
author-written and (b) is not the canonical print of any valid CQL `derive`
(it has no source/produce/using-rule structure). DROP the `query:` line from the
authored example so the example shows only author-writable fields; the
engine-materialized `query` appears only in engine-output context.

REPLACE the example block (lines 1264–1276):

>     provenance
>       at: ts(2026-06-06T11:00:00Z)
>       by: @agent:reasoner
>       derivation
>         from: [ @fact:born-in-uk, @fact:uk-capital-london ]
>         query: "derive fact where subject equals @entity:freddy"
>         rule: "Transitive residence: subject resides where their established residence's locale resides."
>       end derivation
>       method: sym(derived)
>       rationale: "Subject born in the UK; the UK's capital is London."
>     end provenance

WITH (drop the `query:` line; the example now shows only author-writable
derivation fields — `from` and `rule`):

>     provenance
>       at: ts(2026-06-06T11:00:00Z)
>       by: @agent:reasoner
>       derivation
>         from: [ @fact:born-in-uk, @fact:uk-capital-london ]
>         rule: "Transitive residence: subject resides where their established residence's locale resides."
>       end derivation
>       method: sym(derived)
>       rationale: "Subject born in the UK; the UK's capital is London."
>     end provenance

And UPDATE the member-order sentence at line 1278 so it no longer lists `query`
in the authored example's `derivation` order:

REPLACE:

> Members are in canonical CCTF order (§13.5 rule CM): in `provenance`, `at` < `by`
> < `derivation` < `method` < `rationale`; in `derivation`, `from` < `query` <
> `rule`. Every non-string scalar is constructor-typed; the producer key is `by`;
> every block closes with a labeled `end`.

WITH:

> Members are in canonical CCTF order (§13.5 rule CM): in `provenance`, `at` < `by`
> < `derivation` < `method` < `rationale`; in `derivation`, `from` < `rule` (the
> engine-materialized `query` is omitted from this **authored** example — it
> appears only in engine output, where the canonical `derivation` order is `from`
> < `query` < `rule`). Every non-string scalar is constructor-typed; the producer
> key is `by`; every block closes with a labeled `end`.

### Site 4.4 — CNL "never authored at creation" set (engine-materialized marking)

To make the author-forbidden boundary enforceable at the field-table level
(alongside `superseded_at` line 864 / `superseded_by` line 1814), MARK the
engine-derivation fields engine-materialized where the §8.5 field-table / §11.4
field-table declare them. Specifically, in the §11.4 `derivation` field table
(lines 1254–1258), append to the `query` row Notes cell:

REPLACE the `query` row:

> | `query` | `cql-payload` (a `string`, §11.5) | 0..1 | The CQL `derive`
> statement that produced the claim, carried as opaque inert data. |

WITH:

> | `query` | `cql-payload` (a `string`, §11.5) | 0..1 | The CQL `derive`
> statement that produced the claim, carried as opaque inert data.
> **Engine-materialized only; author-forbidden to hand-write** (§11.4, CQL §13.8) —
> present iff a CQL `derive` produced the record. |

This is the only field-table edit strictly required for X3-fields-2; the broader
engine-derivation set (`provenance.method`-on-derived, `derivation.from`,
`derivation.rule`, `provenance.at`-on-derived) is governed by CQL §13.4 /
§17.2's `governance.author_forbidden_field` and need not be re-marked in CNL to
resolve the cross-spec contradiction, since CNL admits them only as engine
output once `derivation.query`'s author-forbidden status is fixed. (Leaving them
as plain omit-only optionals in the CNL field table is acceptable — they are
author-writable opaque data to a stand-alone CNL validator, and the
author-forbidden boundary is enforced by the producing CQL engine. The single
load-bearing cross-spec contradiction is the `derivation.query` boundary, now
aligned.)

---

## CLUSTER 5 — `derivation.rule` CITE (X3-fields-1)

Decision: the string-typed `derivation.rule` field, its `string` type, and the
sym→CNL-SCHEMA-TYPE rejection are declared in CNL §11.4 (the derivation
sub-block: line 1257 "rule | string | 0..1"; line 1262 "A non-string value (for
example a bare sym(…) where a string is declared) is CNL-SCHEMA-TYPE"), NOT in CNL
§11.3 (which is "Methods (closed vocabulary)" — the section ABOUT sym). CQL cites
§11.3 three times; each must point to §11.4. Where the CLC `string` TYPE itself is
meant, cite CNL §4.2.4 (matching CQL line 107).

Spec touched: CQL/1.1 only (§13.2 line 1523, §13.4 line 1563, §13.7 line 1612).
CNL is the correct home and needs no change. Leave CQL line 357's coarse "CNL §11"
provenance-map entry unchanged (correct at section granularity).

### Site 5.1 — CQL §13.2, line 1523

REPLACE:

> The `using rule` clause takes a **quoted string** (the CLC `string` type, CNL
> §11.3) — a free-text prose description of the inference rule, **not** a `sym(…)`.

WITH:

> The `using rule` clause takes a **quoted string** (the CLC `string` type, CNL
> §4.2.4) — a free-text prose description of the inference rule materialized into
> the `derivation.rule` field (CNL §11.4, where line 1257 declares `rule | string
> | 0..1`), **not** a `sym(…)`.

### Site 5.2 — CQL §13.4, line 1563 (the `derivation.rule` bullet)

REPLACE:

> - `core.provenance.derivation.rule` = materialized from the `using rule "…"`
> **quoted string** (the CNL `string` type, CNL §11.3) — an **opaque prose label**
> (invariant (a)), …

WITH:

> - `core.provenance.derivation.rule` = materialized from the `using rule "…"`
> **quoted string** (the CNL `string` type, CNL §4.2.4; the field is declared
> `rule | string | 0..1` in CNL §11.4) — an **opaque prose label** (invariant (a)),
> …

(KEEP the remainder of the bullet — the omit-only / empty-string-ABSENT
materialization and "CNL never sees a `sym(…)` here" — unchanged.)

### Site 5.3 — CQL §13.7, line 1612

REPLACE:

> `using rule "…"` is **mandatory and explicit** (nothing optional, DEC-3): the
> clause takes a **quoted string** (the CNL `string` type, CNL §11.3 — a free-text
> prose description, **not** a `sym(…)`), …

and the trailing clause:

> … which the authoritative CNL field (CNL §11.3) rejects with `CNL-SCHEMA-TYPE`.

WITH (both citations corrected — type to §4.2.4, field/rejection to §11.4):

> `using rule "…"` is **mandatory and explicit** (nothing optional, DEC-3): the
> clause takes a **quoted string** (the CNL `string` type, CNL §4.2.4; the field is
> the `derivation.rule` slot declared `rule | string | 0..1` in CNL §11.4 — a
> free-text prose description, **not** a `sym(…)`), …

> … which the authoritative CNL field (CNL §11.4, the `derivation` sub-block,
> where line 1262 states a bare `sym(…)` in a string slot is rejected) rejects
> with `CNL-SCHEMA-TYPE`.

### Site 5.4 — CQL §13.8 AST (line 1633) — verify only

CQL §13.8 line 1633 already describes `rule` as "the `using rule "…"` **string**"
without a wrong §11.3 cite; no change needed. CQL line 107 already correctly cites
CNL §4.2.4 for the string type; no change needed. CQL line 357 coarse map "CNL
§11" stays unchanged (spans §11.3 + §11.4 at section granularity).

---

## CLUSTER 6 — `cql-payload` CEILING (X4-01)

Decision: name a SINGLE shared number, 4096 NFC bytes, for the cql-payload ceiling
and for the materialized `derivation.query`. CNL keeps its existing 4096-byte
ceiling (`CNL-LIMIT-CQL-PAYLOAD-OVERSIZE`, §11.5/§15.6.1); CQL adds a mandatory
build-time ceiling on a canonical derive's stored `derivation.query` of exactly
4096 NFC bytes (so a canonical derive is guaranteed to fit the CNL ceiling), with
a new `limit_exceeded` sub-code, and each spec cross-cites the other.

Rationale for keeping 4096 (not raising to 65536): the audit's recommended fix is
"which_spec_to_fix: CQL" — bound the produced `derivation.query` at the SAME 4096
number CNL already enforces, and route genuinely large payloads through the
external compaction codec CQL already anticipates (CQL §1.3, §13.5). This is the
minimal coordinated change, touches the fewest sites, and avoids re-opening the
mechanically-verified CNL limit table. The single shared number is **4096**.

Specs touched: BOTH — CQL/1.1 (§13.8 + §17.3 limits table + a new §17.2
`limit_exceeded` sub-code) adds and enforces the ceiling; CNL/1.1 (§11.5) adds a
one-line cross-reference.

### Site 6.1 — CQL §13.8, line 1635 (the "stored `derivation.query`" paragraph) — add the ceiling

APPEND to the end of the line-1635 paragraph (after "the stored copy is the
documented exception (§16.4)."):

> **Stored-query size ceiling.** The materialized `core.provenance.derivation.query`
> — the canonical derive text after the `into`-omission transform — MUST be at most
> **4096** NFC bytes, the **same** ceiling CNL enforces on every embedded
> `cql-payload` (`CNL-LIMIT-CQL-PAYLOAD-OVERSIZE`, CNL §11.5 / §15.6.1). A `derive`
> whose stored `derivation.query` would exceed 4096 NFC bytes is **rejected at CQL
> build time**, before it can mint a record CNL cannot store, with
> `limit_exceeded.derivation_query_size` (§17.3). This guarantees every record a
> conformant CQL `derive` produces is CNL-storable. A genuinely large derivation is
> routed through the external compaction codec (§1.3, §13.5), not stored inline.

### Site 6.2 — CQL §17.3, line 2235–2245 (the mandatory resource-limit table) — add the row

INSERT a new row into the §17.3 limits table (after the `aggregation cardinality`
row, before `matches regex`), so the build-time ceiling is in the single
authoritative limits table:

> | stored `derivation.query` size | 4096 NFC bytes | per produced record (a
> `derive`'s materialized `derivation.query`, after `into`-omission, §13.8) |
> `limit_exceeded.derivation_query_size` |

Note in the surrounding prose (or as a parenthetical on the row) that this ceiling
is **fixed**, coordinated with CNL-LIMIT-CQL-PAYLOAD-OVERSIZE (CNL §11.5), and —
unlike the other rows — is NOT host-lowerable below the CNL value, because a
lower CQL ceiling would still produce CNL-storable records but a host MUST NOT
configure it ABOVE 4096 (that would mint CNL-unstorable records). Add this
sentence after the table:

> The `derivation.query` size ceiling (4096 NFC bytes) is **coordinated with**
> CNL's embedded-payload ceiling `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (CNL §11.5): the
> two specs name the **same** number so a canonical `derive`'s stored query always
> fits a CNL record. A host MAY configure a **lower** ceiling but MUST NOT exceed
> 4096; the limit is part of the §15.3 determinism envelope.

### Site 6.3 — CQL §17.2, `limit_exceeded` class (rank 10), lines 2215–2223 — add the sub-code

INSERT a new sub-code into the `limit_exceeded` (rank 10) enumeration (after
`limit_exceeded.aggregation_cardinality`):

> - `limit_exceeded.derivation_query_size` — a `derive` whose materialized
> `core.provenance.derivation.query` (canonical text after `into`-omission, §13.8)
> would exceed **4096** NFC bytes — the ceiling shared with CNL's
> `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (CNL §11.5). Raised at CQL build time, before
> the record is minted, so a CQL `derive` never produces a CNL-unstorable record.

(Optionally add a matching cheat-sheet row in §2.1 paralleling the other
`limit_exceeded.*` rows; not load-bearing for the cross-spec fix.)

### Site 6.4 — CNL §11.5, line 1292 (the cql-payload size bullet) — add the cross-reference

In the §11.5 string-level validation list, the `4096` bullet at line 1292 reads:

> - its decoded NFC content is at most **4096** bytes; an oversize payload is
> `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (§16);

REPLACE with (adds the one-line cross-reference noting the bound is shared with
and enforced by CQL):

> - its decoded NFC content is at most **4096** bytes; an oversize payload is
> `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (§16). This **same** ceiling is coordinated with
> and enforced by the companion CQL spec: a CQL `derive` rejects at build time any
> statement whose stored `derivation.query` would exceed 4096 NFC bytes
> (`limit_exceeded.derivation_query_size`, CQL §13.8 / §17.3), so every
> CQL-produced record fits this ceiling; genuinely large payloads use the external
> compaction codec (CQL §1.3).

KEEP the CNL §15.6.1 `rule.check` ceiling and the CNL §16 catalog row for
`CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` unchanged (still 4096).

---

## CLUSTER 7 — effective-view GLOSS (X2-GOV-03)

Decision: tighten CQL §6.4's `effective` row to match CNL §12.6's precise relay
condition (canonical-headed chain; every intermediate canonical OR superseded; a
reviewing/rejected/retracted relay or head does NOT exclude). Defer normatively to
CNL §12.6 (the membership predicate), and correct the cross-reference from §12.4
(the stored-state mark) to §12.6.

Spec touched: CQL/1.1 only (§6.4 effective row, line 379).

### Site 7.1 — CQL §6.4, line 379 (the `effective` table row)

REPLACE the row:

> | `effective` | **(default)** `status.state` equals `canonical` **and** not
> superseded by a `canonical` record; supersession applied transitively (CNL
> §12.4). The current truth. |

WITH:

> | `effective` | **(default)** `status.state` equals `canonical` **and** not
> excluded by the CNL §12.6 accepted-replacement closure: there is **no** chain of
> resolved `supersedes` edges reaching the record whose **head** is a `canonical`
> record and whose **every intermediate** is `canonical` **or** `superseded` (a
> `reviewing` / `rejected` / `retracted` relay **or** head does **not** exclude).
> CNL §12.6 is the authoritative total membership predicate; CQL invents no view
> semantics of its own. The current truth. |

This faithfully reproduces CNL §12.6's verdict on a mixed-state chain (a reviewing
relay anywhere breaks exclusion; only a canonical head with canonical/superseded
relays excludes), and points the definition at §12.6 (the predicate), not §12.4
(the stored-state mark).

---

## CLUSTER 8 — `validate` DIAGNOSTIC ORDER (X4-03)

Decision: CQL has two contradictory total orders for the same validate diagnostics
list. §14.3 (line 1830) is correct (it is total over the mixed CNL+CQL code
family: ascending lexicographic over the triple record-id, field-path, code, with
the §15.2 canonical-serialization tie-break as final fallback). §15.1 line 1925
(the "validate result" bullet) wrongly orders "by the §17.1 precedence chain
first" — but §17.1 ranks only the eleven CQL input-malformation classes and gives
no rank to the CNL §16 integrity codes that dominate the list. Make §15.1 DEFER to
the single §14.3 order.

Spec touched: CQL/1.1 only (§15.1 validate-result bullet, line 1925). §14.3 is
correct and unchanged.

(Note on the audit's location label: the audit cites "§16.3 line 1925" and "§15.1
line 1925" — line 1925 is the validate-result bullet inside §15.1 "The four result
shapes." The single edit is to that bullet.)

### Site 8.1 — CQL §15.1, line 1925 (the "validate result" bullet)

REPLACE:

> - **A validate result** is produced by `validate`. It is the **diagnostics
> list**: an ordered list of the §17 structured diagnostics raised by the built-in
> and custom checks, each carrying its
> `{ code, class, location, offending_token, expected_set, message }` payload
> (§17.2). The list is ordered by the §17.1 precedence chain first, then by the
> §15.2 total order over each diagnostic's canonical serialization, so two
> processors reading only this specification emit the diagnostics in the identical
> order. An empty diagnostics list (`[]`) is the defined "all checks passed" result
> (CNL §8.5 PRESENT-empty distinction), never an absent result.

WITH:

> - **A validate result** is produced by `validate`. It is the **diagnostics
> list**: an ordered list of the §17 structured diagnostics raised by the built-in
> and custom checks, each carrying its
> `{ code, class, location, offending_token, expected_set, message }` payload
> (§17.2). The list is ordered by the **validate diagnostic order of §14.3** —
> ascending lexicographic over the triple `(record-id, field-path, code)`, with the
> §15.2 canonical-serialization tie-break as the guaranteed-total final fallback.
> The §17.1 precedence chain orders **only** CQL input-malformation classes and is
> **NOT** used to order validate findings (§14.3), because it assigns **no** rank
> to the CNL §16 integrity codes (`CNL-SCHEMA-*`, `CNL-REFERENCE-*`,
> `CNL-GOVERNANCE-*`, `CNL-TEMPORAL-INTERVAL`, `CNL-INTEGRITY-SEAL-*`,
> `CNL-SCHEMA-RULE`) that dominate the list. Two processors reading only this
> specification emit the diagnostics in the identical order (§14.3, §17.4). An
> empty diagnostics list (`[]`) is the defined "all checks passed" result (CNL §8.5
> PRESENT-empty distinction), never an absent result.

This makes §15.1 defer to §14.3 (the single, total, mixed-family order) and
removes the §17.1-first contradiction — preserving the §17.4 determinism guarantee
for diagnostics about CNL data.

---

## CLUSTER 9 — `recorded_at` CNL §5 EXAMPLE (X5-01)

Decision: CNL §5 orientation walkthrough (line 520) still says `recorded_at` is
ingest-time materialized, contradicting the deleted-materialization invariant
(CNL §10 lines 1168/1174, §8.5 line 849, CQL §9.3 line 944). `recorded_at` is
optional / author-supplied / immutable, NEVER materialized at ingest or read time
by any tool. The transaction-time end is `superseded_at`, not a materialized
`recorded_at`. Fix the §5 line to match §10 / §8.5 / CQL §9.3.

Spec touched: CNL/1.1 only (§5 orientation walkthrough, line 520). CNL §10, §8.5
and CQL §9.3 are correct and are the authoritative statements §5 must conform to.

### Site 9.1 — CNL §5, line 520 (the "No value is inferred on omission." bullet)

In the line-520 bullet, REPLACE the trailing clause:

> … the omitted `observed_at`/`recorded_at` mean exactly "not stated" (ABSENT,
> §4.4), with no value substituted — `recorded_at`, when present, is
> system-materialized by the ingesting tool and never fabricated by an authoring
> model (§10).

WITH (aligns the sentence with what §10 / §8.5 / §13.2 actually say, removing the
false "system-materialized by the ingesting tool" claim and the misleading §10
citation):

> … the omitted `observed_at`/`recorded_at` mean exactly "not stated" (ABSENT,
> §4.4), with no value substituted — `recorded_at` is **authored at creation, then
> immutable**, and is **never** materialized, reconstructed, or fabricated by any
> tool — not at ingest time, not at read time, and not by an authoring model (§10,
> §8.5, §13.2). (A CQL engine is such an ingesting tool: a CQL `assert` does not
> fill `recorded_at`, CQL §9.3.)

KEEP the rest of the line-520 bullet (the `confidence` / `valid_to: none` /
transition-ordering clauses) UNCHANGED. The neighboring `meta.created` /
`meta.updated` "System-materialized" lines (671–672) are a different base-level
field and are correct — leave them untouched.

---

## Cross-spec consistency check (post-edit)

- Cluster 1 + Cluster 2: After deleting `convert` and rewriting the numeric
  paragraphs, CNL §4.2.3 and CQL §3.0/§111 agree: int and dec are distinct types,
  no conversion, comparison preorder is the only cross-type interaction, and the
  int-before-dec tie-break is NOT a CQL sort tie-break. CQL collect/sort →
  canonical-JSON code-point (dec-before-int). No residual contradiction.
- Cluster 3 + X6-1 + X6-2: CQL §10.6 / §11.2 / §14.2 / §17.2 / §2.1 now all gate
  the fork on a SECOND CANONICAL superseder, matching CNL §12.4.3; the deferred
  cascade raises governance.supersession_fork / governance.supersede_already_
  superseded before execution at canonical arrival; the "fork-free by construction"
  claim is softened to "fork-free once supersession reaches canonical." The
  worked X6-1 sequence now has a named pre-execution rejection.
- Cluster 4 + Cluster 5: derivation.query author-forbidden in both specs; the
  §11.4 worked example no longer hand-authors a query; derivation.rule cites point
  to CNL §11.4 (field) / §4.2.4 (type), not §11.3 (methods/sym).
- Cluster 6: single shared number 4096 stated in both specs; CQL enforces it at
  build time; CNL cross-references it. A canonical derive is guaranteed CNL-storable.
- Cluster 7 + Cluster 8: CQL §6.4 effective row defers to CNL §12.6 (precise relay
  predicate); CQL §15.1 validate-result bullet defers to §14.3 (single total
  order). No internal contradictions remain.
- Cluster 9: CNL §5 line 520 conforms to §10 / §8.5 / CQL §9.3 — recorded_at is
  author-supplied/immutable, never tool-materialized.

All examples remain PARSE-VALID: the only example edited is the CNL §11.4
provenance block (Cluster 4), which becomes a smaller but still well-formed
provenance block (drops one optional `query:` line; `from` + `rule` remain, member
order canonical). No grammar production is touched in either spec.
