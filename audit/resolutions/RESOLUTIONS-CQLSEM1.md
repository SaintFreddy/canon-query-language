# RESOLUTIONS — CQL/1.1 Semantic Audit 1 (cql_semaudit1.json)

Resolves all **34** verified CQL/1.1 SEMANTIC findings (4 critical, 15 major, 14 minor, 1 nit) in
`raw2/cql_semaudit1.json`. Every fix is a semantic correction applied in place to
`canon-query-language-spec-v1.1.md`; the grammar is unchanged and every example remains parse-valid
(the only example touched for parse purposes is §19.13, which loses an `%at` line it must not carry —
see CLUSTER D). Authoritative basis where cross-spec: CNL/1.1 (`canon-notation-language-spec-v1.1.md`)
is the home of the Common Lexical Core (CLC) and the bi-temporal/lifecycle model; CNL Table TM-1 and
CNL §10/§12 are cited as the governing source. All edits comply with DECISIONS.md (DEC-1..4) and
PATCH-round3.md. Field/code/keyword names are written in plain text below.

Section/line numbers reference the spec **as audited** (pre-edit line numbers from the findings). Where
an edit shifted later line numbers, the rule text is pinned by section + anchor phrase, not by absolute
line.

---

## CLUSTER A — Retract worked example records the wrong terminal state (CRITICAL)
Findings: S1-01 (critical), S4-01, S5-03, S6-02 (critical) — one defect, one site.

**Site:** §19.17 prose, "Retract an already-recorded erroneous claim."

**Defect:** The prose said a `retract` sets `status.state` to `rejected` — contradicting §12.2 (sets
`retracted`), the §11.1 reachability table, the §12.4 AST (`to: retracted`, `cause: erroneous`), the
§6.4 view menu, and CNL §12.2 Table (retract → retracted / erroneous; reject → rejected / not_accepted).
This collapses the reject/retract non-overlap keystone in the highest-imitation-weight section (§19).

**Rule text (now in §19.17):**
> `retract` withdraws an already-recorded claim (incl. from canonical) found to be erroneous; the
> record's `status.state` becomes **`retracted`** with cause `sym(erroneous)` — distinct from `reject`'s
> `rejected` / `not_accepted`. `reject` and `retract` are non-overlapping (§11–§12); the keyword is the
> machine-visible discriminator.

Also corrected the trailing non-overlap pointer "(§11)" → "(§11–§12)" since retract is specified in §12.
No normative semantics changed elsewhere (they were already correct); this aligns the example prose.

---

## CLUSTER B — `transition … to canonical` is not base-dependent
Findings: S1-02, S2-04.

**Sites:** §11.1 legal-move table (the `canonical` row); §11.2 transition semantics bullet; §11.2
acceptance-gate bullet.

**Defect:** CQL gated the `submitted`/`waiting_room` → `canonical` advance on an undefined "where the base
permits an advance / forbids skipping review" predicate. CNL Table TM-1 (CNL §12.3, the matrix rows for
`submitted`/`waiting_room`/`proposed` → `canonical`) marks all three as **unconditional** legal "advance"
moves, and CNL §12.3 declares the matrix total with no implementation-defined transition; CNL §2.1 fixes
that conformance level changes only which documents are rejected, never the meaning of an accepted one
(transition legality is not a level-polymorphic check). The base-conditional gate is therefore invented
and contradicts the cited source.

**Rule text:**
- §11.1 `canonical` legal-source cell now reads: "`proposed`, `submitted`, or `waiting_room` (any
  reviewing state — an unconditional advance, CNL §12.3 Table TM-1)." The "where the base permits an
  advance" qualifier is deleted.
- §11.2 transition-target bullet now reads: "An advance to `canonical` from any reviewing state
  (`submitted`, `waiting_room`, `proposed`) is **unconditionally legal** (CNL §12.3 Table TM-1; there is
  no base-dependent 'skip-review' gate). An illegal move — any out-of-terminal move, or the three
  forbidden bare withdrawn/derived targets — is `governance.illegal_transition`." The illegal example
  "`submitted → canonical` where the base forbids skipping review" is deleted; the genuinely
  base-independent illegal cases (out-of-terminal, self-loop, bare withdrawn/derived targets) are kept.

**Kept separate (legitimate):** §11.2's acceptance-gate bullet retains the distinct rule that an
`assert` / `with new` / `produce` may not ENTER `canonical` directly at a governed/strict base. It was
sharpened to state this is a separate entry-statement restriction (which entry state a new-record
statement may name), not a transition-advance legality rule, and reconciled to "rejected at both governed
and strict" per CLUSTER C.

---

## CLUSTER C — Author non-pending status: uniform reject at GOVERNED and STRICT
Findings: S1-03, S1-04, S1-05, S2-05. Adopts option (a): drop flooring entirely.

**Sites:** §9.2 bullet 1 (curation gate) and bullet 1's "any state"; §10.3 (inline `with new`
successor); §13.7 (produce gate); §13.1 invariant (c); §17.2 catalog; §9.7 negative example; §13 negative
example; §19.25 one-per-code table.

**Defect:** §9.2 said author `status: canonical` is *rejected* at strict but *floored to a pending state*
at governed; §10.3 said the inline successor is *floored at governed OR strict*. Mutually exclusive at
strict. Flooring was also under-specified (which of three pending states?), carried no diagnostic code,
and silently changed an accepted record's `status.state` as a function of level — which CNL §2.1
prohibits (level-meaning-invariance / no meaning drift) and which breaks `parse(print(A)) == A`. Bullet 1
also said "at a core base the author may assert any state," literally overriding bullet 2's structural
prohibition on terminal/derived entry states.

**Single uniform rule (now in §9.2, §10.3, §13.7):** A non-pending author entry state (`canonical` or any
non-pending state) on an `assert` / inline `with new` successor is:
- **core base:** accepted as written (core runs no curation gate), subject to the bullet-2 structural rule;
- **governed base:** rejected with `governance.curation_gate`;
- **strict base:** rejected with `governance.curation_gate`.

There is **no flooring or silent rewrite** on any path; the executed record's `status.state` always equals
the authored value (honoring CNL §2.1 level-invariance and preserving `parse(print(A)) == A`). A record
reaches `canonical` only via an explicit `transition` (§11). This matches the `produce` gate (§13.7)
exactly. `produce` raises `governance.curation_gate` at **every** level (a derived record must never enter
canonical/effective), whereas `assert` / `with new` raise it only at governed and strict.

**Uniform error code:** The produce gate's old code `governance.derive_produce_effective` is **renamed**
to `governance.curation_gate` and made the single uniform curation-gate code across assert / with-new /
produce. Updated at: §13.1 invariant (c); §13.7; §17.2 catalog entry; the §13 negative-example comment;
the §19.25 one-per-code table row. New §17.2 catalog text:
> `governance.curation_gate` — a non-pending author entry state where the curation gate forbids it: an
> `assert` or inline `with new` successor naming `canonical` (or any non-pending state) at a **governed**
> or **strict** base (§9.2, §10.3), or a `produce` naming `canonical`/`superseded`/`rejected`/`retracted`
> at **any** level (§13.7). A record reaches `canonical` only via an explicit `transition` (§11); the gate
> never floors or rewrites, it rejects.

**S1-05 (core "any state" vs structural rule):** §9.2 bullet 1 now reads "at a core base the author may
assert any state **the structural rule of the next bullet permits**, because `core` does not run the
curation gate," making bullet 1 explicitly conjunctive with bullet 2 (terminal `rejected`/`retracted` and
derived `superseded` are never entry states at any level).

**Citation fix:** Removed the inaccurate attribution that the curation gate is "the CNL conformance-level
curation contract (CNL §2.1)"; CNL §2.1 defines level-meaning-invariance, not a curation/flooring contract.

**§9.7 negative example replaced:** The old `governance.author_forbidden_field` example asserting
`recorded_at` is now invalid (author-supplied recorded_at is legal — see CLUSTER D). It is replaced with a
valid `governance.curation_gate` example (an `assert` with `status: canonical` at a governed/strict base).
The adjacent structural-rule example's comment was tightened to "governance (structural rule)."

---

## CLUSTER D — `recorded_at` cross-spec alignment (CRITICAL)
Finding: S6-01 (critical). CNL/1.1 is authoritative for the CLC temporal model.

**Sites:** §9.3 (the core authoritative statement); §4.6 closed-E-default rule; §4.6 time-bearing
predicate; §6.6 closed-E-default rule; §6.6 monotonicity sentence; §6.5 `recorded_at` travel axis; §13.4
(derive engine-materialized fields); §16.1 assert-AST note; §17.2 `author_forbidden_field` code; §10.4
supersede semantics; §14.2 `temporal` built-in check; §19.13 worked assert.

**Defect:** CQL mandated engine-materializing `core.temporal.recorded_at = E` and forbidding author
supply (`governance.author_forbidden_field`). CNL/1.1 §10/§13.2 defines the **opposite** with RFC-2119
force: `recorded_at` is an OPTIONAL (0..1, omit-only), **author-supplied-at-creation, then immutable**
core field, **never** reconstructed/materialized/fabricated by any tool — not a read-time processor, not
an ingesting tool, not an authoring model. A CQL engine is an ingesting tool. The transaction-time END of
a superseded record is the mutable status-side `status.superseded_at` (CNL §10, §12.4), not a core field
and not the superseder's recorded_at.

**Rule text (the new authoritative statement, §9.3):**
> `core.temporal.recorded_at` is an OPTIONAL (0..1, omit-only) transaction-time-start field, authored at
> creation and then immutable as part of `core`, and **never** reconstructed, materialized, or fabricated
> by any tool. CQL is such an ingesting tool, so a CQL `assert` **does not fill `recorded_at`**: it is
> carried into the new record **only if the author supplies it**, and **stays ABSENT** ("not stated")
> when omitted. There is **no** E-default for `recorded_at` and **no** author-forbidden-field rejection
> for it — `recorded_at` is treated exactly as `valid_from` already is. The transaction-time **end** of a
> record is the mutable status-side `status.superseded_at`, set by the `supersede` operation on the
> predecessor alongside `status.superseded_by`.

State CNL is authoritative for the CLC temporal model (added in §9.3).

**Specific edits:**
- §4.6 / §6.6 closed-E-default rules: removed "a materialized recorded_at is E"; recorded_at joins
  valid_from as authored-never-defaulted; an omitted recorded_at stays ABSENT, it does not default to E.
- §4.6 time-bearing predicate: recorded_at is no longer an "E-defaulting stamp," so an `assert` is no
  longer automatically time-bearing on its account.
- §6.5 `recorded_at <instant>` travel axis: reads author-supplied recorded_at where present; a record
  whose recorded_at is ABSENT has an unbounded-early transaction-time start and is kept for every instant
  (the transaction-time parallel to an absent valid_from).
- §13.4: a `derive` does **not** fill recorded_at; the five derive provenance fields (`method: derived`,
  `derivation.from/rule/query`, `provenance.at = E`) remain engine-materialized/author-forbidden, but
  recorded_at is removed from that set.
- §16.1 assert-AST note: an author-supplied recorded_at is an ordinary immutable `core` member carried
  verbatim; only `seal` is engine-materialized-not-in-authored-AST.
- §17.2 `governance.author_forbidden_field`: removed "the processor-filled recorded_at" from the field
  set (leaving `provenance.method` on a derive, `derivation.from/rule/query`, `provenance.at` on a derive,
  and `seal`), with an explicit note that recorded_at is **not** in this set.
- §10.4 supersede semantics: the supersession operation now **sets the predecessor's
  `status.superseded_at`** (the transaction-time end, mutable status, parallel to `superseded_by`,
  = the instant the successor reached canonical), alongside `state := superseded` and the lifecycle
  append; no recorded_at is written or rewritten. The §6.6 and §10.4 monotonicity sentences were reworded
  from "share recorded_at = E" to "share the supersession event instant E (bound `≤`)".
- §14.2 `temporal` check: well-defined for absent recorded_at — a record whose recorded_at is ABSENT is
  excluded from the predecessor/successor recorded_at pairing (never "after" anything); the
  transaction-time end is checked by `supersession`, not `temporal`.
- §19.13 worked assert: no longer "always time-bearing"; it writes `provenance.at` explicitly, supplies
  no recorded_at, uses no now/today/age, so it is **not** time-bearing and the `%at` line is **removed**
  (a non-time-bearing module carrying `%at` would be `temporal.evaluation_instant_forbidden`). Example
  remains parse-valid.

---

## CLUSTER E — Function totality
Findings: S2-01 (critical), S5-01, S2-02, S2-03.

**(a) avg precision (S2-01, S5-01).** Sites: §7.4.2 avg row + worked note; §23.1 avg row; §23.3 avg
worked paragraph. The CLC defines `dec` as arbitrary-precision/unbounded with **no** pinned rounding
scale (CNL §4.2.3), so the old "CLC-pinned dec scale (§3.0)" reference resolved to nothing and avg(1/3)
had no defined result. **Pinned in §23.3:** a **computed** `dec` whose exact value does not terminate is
rounded **half-to-even to 34 significant decimal digits** — the sole rounding target for any
non-terminating computed `dec` in CQL; a terminating exact quotient is returned exactly. All four
"CLC-pinned dec scale" sites now reference this §23.3 constant. Worked example fully spelled:
`avg([int(1), int(0), int(0)])` = `int(1)/int(3)` → the single finite canonical
`dec(0.3333333333333333333333333333333333)` (34 fraction digits, half-to-even).

**(b) duration_between / age (S2-02).** Sites: §7.4.3 rows; §23.2 rows.
- `duration_between(a, b)` pinned as the **signed pure-seconds** duration: the exact UTC-instant
  difference (a `date` operand taken at `T00:00:00Z`, a `ts` normalized to UTC) projected to the single
  canonical `dur(PTnS)` form — eliminating calendar-decomposition ambiguity (no Y/M/D designators, which
  CNL forbids carrying across, CNL §4.2.3); uniquely determined and matching seconds-based dur equality.
- `age(t)` pinned as the count of **completed `(month, day)` anniversaries** of `t`'s UTC date at or
  before `E`'s UTC date, signed; anniversary-based (never 365.25-based); explicit **Feb-29 rule** (a
  Feb-29 anchor completes its anniversary on Mar-1 of a non-leap E-year).

**(c) min/max over non-ordered / mixed types (S2-03).** Sites: §7.4.2 min/max rows + note; §23.1.
`min(x)` / `max(x)` now **require all non-`none` inputs to share one ordered domain** (`{int,dec}` |
`{date,ts}` | `dur`); a non-ordered input type (`string`, `sym`, `bool`, `reference`) or a cross-domain
mix is a `type` error, code `function_type`, consistent with sum/avg. Strings are not ordered (§7.4.5) —
no code-point fallback for min/max (string ordering is reached only via `order by` and the §15 tie-break).
This closes the totality gap; §7.4 already claims totality "including the mixed-type case."

---

## CLUSTER F — Error-code & class coverage
Findings: S3-1, S3-2, S3-3, S3-4, S3-5, S4-02.

**(a) Closure claim scoped (S3-1).** Sites: §0 (header line), §2, §17 intro. The unqualified "every MUST
maps to one §17 code" was false for positive/behavioral MUSTs (atomicity, total-order determinism,
no-authorization, no ambient I/O, canonical printing, the read_only floor). All three now read: every
MUST / MUST NOT **that a CQL input can violate** maps to exactly one §17 code; the remaining MUSTs are
positive processor/host obligations whose conformance is verified by the §19 corpus and the round-trip /
atomicity properties, **not** by a rejection code. §17 codes are exclusively input-malformation
rejections.

**(b) Class count fixed (S3-2, S4-02).** Sites: §17.1 (two occurrences). "twelve error classes" /
"total over the twelve classes" → "eleven" (the precedence chain and §17.2 catalog enumerate exactly
eleven: lex, syntax, reference, binding, type, capability, governance, duplicate, temporal,
limit_exceeded, version; the removed `ambiguous_base` was the absent twelfth, and `produced_id.invalid`
rides at the syntax rank, not a class).

**(c) comparator_arity class reconciled (S3-3).** Site: §17.1 rider. `comparator_arity` was listed in the
"ride at binding or syntax" rider but is `type.comparator_arity` (rank 5) in the §17.2 catalog, §7.2, and
Appendix C. The rider now lists `function_type`, `function_domain`, `comparator_arity`,
`comparator_domain`, and `none_operand` all at `type` (rank 5); `multi_base_write`, `self_out_of_scope`,
`aggregate_misplaced`, `empty_read_binding` at `binding`; `left_operand_restricted` at `syntax`. The
catalog, §7.2, and Appendix C were already correct (type) and are unchanged.

**(d) `$param` is a legal left operand (S3-4).** Sites: §5.3; §18.1. The self-contradictory "A parameter
MUST NOT be a comparison left operand" (immediately contradicted by its own parenthetical and by the
§7.1 grammar `left-operand = path | function-call | parameter`) is deleted. §5.3 now states a parameter
**MAY** be a comparison left operand; only a literal and a reference are excluded
(`syntax.left_operand_restricted`), never a parameter. §18.1 strikes "including the comparison left
operand" from the forbidden list while retaining the true guarantee that a `$param` can never be a
keyword, comparator, group head, clause, or statement.

**(e) Lone SHOULD has a stated consequence (S3-5).** Site: §17.1. The "SHOULD report as many independent
problems as it can" now states its non-compliance consequence: a processor that reports only the first
diagnostic is still conformant but provides a weaker repair signal, and the precedence-ordered FIRST
diagnostic (and its code) is identical either way.

---

## CLUSTER G — Cross-references & counts
Findings: S4-03, S4-04, S4-05, S4-06, S4-07, S6-05.

- **S4-03** (§9 intro): "seven governed-mutation statements (… and validate's read-only sibling)" →
  "six governed-mutation statements (assert, supersede, transition, reject, retract, derive); the
  read-only `validate` (§14) is the seventh governed statement but mutates nothing." (validate is
  read-only, §14.)
- **S4-04 / S6-05** (§9.2, §11.1, §16.1): deleted the stale pre-assembly fragment pointers
  "part-06 §6.4" and "part-11 §11.1", leaving the correct "CNL §12.1" for the closed seven-state set.
- **S4-05** (§14.1): "(CNL §2.6, §12.6)" → "(CNL §2.1, §12.6)" (CNL §2 has only §2.1 and §2.2; §2.6 does
  not exist; level-invariance is carried by §2.1 and §12.6).
- **S4-06** (§19 preamble): "(a CNL Composition check: value, §19.17)" → "§19.23" (the embedded-condition
  example); "§19.18 shows a non-time-bearing module" → "§19.19" (the `validate` example that carries no
  `%at`; §19.18 is the time-bearing `derive`).
- **S4-07** (§26.1 vs header): media type for the `.cql` text surface reconciled to
  `application/vnd.canon-query+text` in §26.1, matching the header (line 7) and the CNL `+text`
  convention.

---

## CLUSTER H — CNL companion travel-clause drift (CROSS-SPEC, owned by CNL agent)
Finding: S6-03. **No CQL edit; flagged for the CNL-reconcile owner.**

CNL §10 line 1180 ("Consumption by CQL") still describes the CQL travel surface in the pre-hardening
spelling: "an `as of valid <instant>` selection" and (twice) "an `as recorded <instant>` selection." CQL
renamed these to the first-token-distinct openers `valid_at <instant>` / `recorded_at <instant>` (§6.5,
§20.4, Appendix A; `of` has zero productions and is not reserved). The CNL prose teaches a CQL surface the
CQL grammar rejects. **Required CNL edit (CNL §10 line 1180, the sole residue locus):** replace
"`as of valid <instant>`" → "`valid_at <instant>`" and both "`as recorded <instant>`" →
"`recorded_at <instant>`". This was verified present in CNL during this pass but is **not** applied here,
per ownership (the CNL/1.1 file is the CNL-reconcile agent's surface).

---

## CLUSTER I — Internal-process citation strip (global cleanup)
Finding: S6-04. Applied to the CQL file (this owner's surface).

Removed **all 379** internal hardening-process citations from the published CQL text: change-set IDs
(R#, including "R3+R4"), gap-fix IDs (G:CQL-G#), reconciliation-patch IDs (P-CQL-#), locked-decision IDs
(DEC-#), rubric criterion IDs (L#/H#), and the gate token M-FINAL. Where a parenthetical carried real
navigational value, the in-spec § cross-reference was kept and only the process tag removed (e.g.
"(§16.1, G:CQL-G8)" → "(§16.1)"); pure-provenance parentheticals were deleted whole (e.g. "(R8)"); inline
sentence anchors were rewritten ("the DEC-1 conformance corpus" → "the conformance corpus (§19)";
"R27 makes from/into required" → "the now-required from/into delete the single-base elision"). Final
grep confirms **zero** remaining `R#` / `G:CQL-G#` / `P-CQL-#` / `DEC-#` / `M-FINAL` / `H#` / `L#` tokens
in the CQL file. The strip was verified to leave the EBNF, code fences, and prose intact (two
`function-call` EBNF lines and one `eval-pragma` line had their `"("`/`"ts("` spacing restored after the
mechanical pass; the ASCII cheat-sheet double-spacing at §20.10 is pre-existing and untouched).

> Note: the CNL companion carries its own process tags; those belong to the CNL owner and are not touched
> here (parallel to CLUSTER H ownership).

---

## CLUSTER J — node operand, graph-fn none behavior, contradictions check
Findings: S1-06, S5-02, S6-06, S2-06, S5-04.

**(a) `node` operand category defined (S1-06).** Sites: §7.6 (new paragraph) + §23.2 mirror note. The
`node` argument of `exists_path` / `degree` is now defined as the subset of the §7.1 `operand` grammar
that denotes an in-base record: a `reference`, a `resolve(…)` result, or a bound record variable
(`bound-var`). Any other operand category in the node position is a `type` error (code `function_type`),
paralleling `resolve(<non-reference>)`. Worked positive forms added: `degree(@entity:freddy, outgoing)`,
`degree(f, outgoing)`, `exists_path(@entity:a, @entity:b, "depends_on")`.

**(b) degree none-tolerance contradiction resolved (S5-02, S6-06).** Sites: §7.5; §7.6 intro; §23.3
none-argument preamble; §7.4.3 cross-ref label. The set was previously framed as "three none-tolerant
functions … each returns a defined value rather than erroring," which is false for `degree(none)` (a
`type.function_type` error by the missing-node convention). The framing is changed from a uniform
"none-tolerant / returns a value" to **"the three graph functions, each with a defined per-function
`none`/unresolved behavior"**, stated explicitly: `resolve(none)` → `none`; `exists_path(none, …)` →
`bool(false)`; `degree(none)` / `degree(<unresolved>)` → `type.function_type` (a missing node is not a
degree-zero node). So `resolve` and `exists_path` absorb `none`; `degree` rejects it. The enumeration
stays closed; the per-function inline disclosures are kept. (`resolve` and `exists_path` individual rows
retain the accurate "none-tolerant" label; the set-of-three framing no longer claims all three return a
value.)

**(c) contradictions check object-comparison (S2-06, S5-04).** Site: §14.2 contradictions row. The check
is made total across the heterogeneous object split-keys and across `none`:
> Two **`fact`** records (records populating `core.content.predicate`; other kinds are excluded) in the
> `effective` view whose **subject** content is data-equal under §16.2 canonical-JSON equality (the
> populated one of `subject_ref` / `subject_text` — a ref-vs-text subject mismatch is different subjects,
> never a contradiction), whose `predicate` is equal, but whose **object** content (the single populated
> one of `object_ref` / `object_text` / `object_value`, CNL §9.3) is **not** data-equal under §16.2, with
> overlapping valid-time. Two records populating **different** object split-keys are by construction not
> data-equal and ARE flagged (e.g. `object_ref: @entity:teal` vs `object_text: "teal"`); `object_ref` is
> compared by canonical `@base::ns:id`. A record whose object slot is `none`/absent is **excluded** from
> pairing and is never counted as "different" against a present value.

The §14.2 `temporal` check row was also tightened in the same pass (see CLUSTER D) so an absent
recorded_at is well-defined.

---

## Cross-cutting verification performed
- `grep` confirms zero remaining: `R#` / `G:CQL-G#` / `P-CQL-#` / `DEC-#` / `M-FINAL` / `H#` / `L#`;
  `derive_produce_effective`; "twelve" classes; "CLC-pinned"; retract-→-rejected; "where the base
  permits/forbids skipping review".
- `governance.curation_gate` used consistently (7 sites) across §9.2, §10.3, §13.1, §13.7, §17.2, the
  §13 negative example, and the §19.25 table.
- Media type `application/vnd.canon-query+text` matches in the header and §26.1.
- EBNF integrity restored where the mechanical strip touched `"("` / `"ts("` spacing (two `function-call`
  lines, one `eval-pragma` line); all `end-stmt("…")` meta-productions intact.
- §19.13 verified to remain a parse-valid (now non-time-bearing) module after removing `%at`.

## Out of scope / handed off
- CLUSTER H (CNL §10 line 1180 travel-clause rename): documented above; the edit belongs to the
  CNL-reconcile owner and is **not** applied to `canon-notation-language-spec-v1.1.md` here.
