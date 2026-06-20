# RESOLUTIONS — CQL/1.1 Semantic Audit 2 (cql_semaudit2.json)

Resolves all **18** verified CQL/1.1 SEMANTIC findings (2 critical, 8 major, 8 minor) in
`raw2/cql_semaudit2.json`. Every fix is a semantic correction applied in place to
`canon-query-language-spec-v1.1.md` (the assembled spec — the single authored surface; the
`build/cql/part-NN.md` fragments are a stale pre-assembly snapshot owned by the build step and are
**not** edited here, paralleling RESOLUTIONS-CQLSEM1). The CQL grammar is unchanged (mechanically
verified conflict-free), and **every example remains parse-valid** — only comment annotations and
prose were touched in example blocks; no parse-relevant token changed. Cross-spec authority: CNL/1.1
(`canon-notation-language-spec-v1.1.md`) is the home of the Common Lexical Core and the
bi-temporal/lifecycle/supersession model; CNL §8.5, §10, §12.4, §12.6, §13.4, and §16 are cited as
the governing source. All edits comply with DECISIONS.md (DEC-1..4). Field / code / keyword names are
written in plain text below.

Section/line numbers reference the spec **as audited** (pre-edit line numbers from the findings).
Where an edit shifted later line numbers, the rule is pinned by section + anchor phrase, not by an
absolute line.

---

## CLUSTER A — Error-code coverage
Findings: S1-001, S3-001 (critical), S3-002, S3-003, S3-004, S3-005, S5-01.

### S1-001 — new code `governance.illegal_entry_state` for the terminal/derived entry-state rule

**Defect:** A new-record `assert` / inline `with new` / `produce` whose authored `status:` names a
terminal/derived state (`rejected` / `retracted` / `superseded`) violated a structural governance rule
with **no** enumerated §17 code. `curation_gate` did not cover it (it is `canonical`-only and off at
`core`), and the §9.7 negative example was the only one in the spec annotated with no exact code
("# governance (structural rule)"). `produce` routed the same case to `curation_gate`, conflating two
distinct rules.

**Fix (adopted option a):** Added **one** code `governance.illegal_entry_state`, used consistently
across `assert` / `with new` / `produce`, fired at **any** conformance level (including `core`).
`curation_gate` is now scoped to the single **accepted** state `canonical` (level-dependent); the
terminal/derived states are `illegal_entry_state` (structural, every level).

**New §17.2 catalog text (governance class):**
> `governance.illegal_entry_state` — a new-record statement whose authored `status:` names a
> terminal/derived state — `rejected`, `retracted`, or `superseded` — as an entry state: an `assert`,
> an inline `with new` successor, or a `derive` `produce` (§9.2, §10.3, §13.1(c), §13.7). This is a
> structural governance rule (a terminal/derived state has no withdrawal event and no predecessor at
> insertion), fired at any conformance level including `core` — distinct from the level-dependent
> `curation_gate` (which governs only the accepted state `canonical`). One code for the terminal/derived
> case across all three new-record statements.

**Sites edited:** §9.2 bullet 1 (curation_gate scoped to `canonical`; "or any non-pending state"
removed); §9.2 bullet 2 (names `governance.illegal_entry_state`, "any level incl. core"); §10.3 (inline
`with new` successor: adds the `illegal_entry_state` rule alongside the `canonical` curation_gate);
§13.1(c) (produce: `canonical` → `curation_gate` at every level; `superseded`/`rejected`/`retracted` →
`illegal_entry_state` at every level); §13.7 (same split, stated explicitly so the terminal/derived
case is named identically across all three statements); §9.7 example annotation (line 1011: now
`# governance.illegal_entry_state`); §17.2 catalog (new entry after `curation_gate`); §17.1 rider
(`illegal_entry_state` rides at `governance`); §19.25 table (new row).

### S3-001 (critical) — validate built-in checks now surface enumerated codes; false closure fixed

**Defect:** §14.3 / §15.1 required every validate diagnostic to carry a `{ code, class, … }` payload,
but the six built-in checks (`schema`, `references`, `contradictions`, `supersession`, `temporal`,
`seals`) had **no** codes in the §17 catalog, which §17 line 2087 declares "exclusively
input-malformation rejections" — a false exhaustive-closure claim over an entire mandated diagnostic
surface.

**Fix:** Stated that each built-in check yields the **existing** code for its violation, drawn from the
catalog appropriate to the finding — these are **base-integrity** diagnostics about already-stored CNL
data, so their home is the CNL §16 integrity catalog, plus one new CQL-side contradictions code:
- `schema` → the CNL `CNL-SCHEMA-*` code of the specific violation (schema class).
- `references` → `CNL-REFERENCE-DANGLING` / `CNL-REFERENCE-UNRESOLVED-BASE` (reference class; severity
  scoped by the strictness selector).
- `supersession` → `CNL-GOVERNANCE-SUPERSEDE-CYCLE` (cycle/self), `CNL-GOVERNANCE-TRANSITION-ORIGIN`
  (fork), `CNL-REFERENCE-DANGLING` (orphan / missing target).
- `temporal` → `CNL-TEMPORAL-INTERVAL` (interval inversion; see S1-002).
- `seals` → `CNL-INTEGRITY-SEAL-MISMATCH` / `CNL-INTEGRITY-SEAL-FORM` (integrity class).
- `contradictions` → the **new** CQL code `governance.contradiction` (CNL has none: a CNL base is not
  invalid for two contradictory canonical facts).

The §17 closure claim is reconciled to be **true**: the §17 catalog remains exclusively
input-malformation query-text rejections; validate base-integrity diagnostics are a **separate**
diagnostic family with codes in CNL §16 (plus the one CQL `governance.contradiction`).

**New §17.2 catalog text (governance class):**
> `governance.contradiction` — the one CQL-side base-integrity code, emitted only by the `validate`
> `contradictions` built-in check (§14.2): two `fact` records in the `effective` view with data-equal
> subject and predicate, non-data-equal object, and overlapping valid-time (the §6.5 interval-overlap
> predicate). It is not an input-malformation rejection of query text (a CQL statement cannot trigger
> it) — it is a validate base-integrity diagnostic, present so the `contradictions` check has a stable
> enumerated code. It rides at the `governance` rank for diagnostic ordering (§15.1).

**Sites edited:** §14.2 (added a **Diagnostic code(s)** column to the check table, one code per check
row; added the lead-in stating the CNL §16 / `governance.contradiction` source rule); §14.3 (replaced
"the §17 structured payload" with the structured-**shape** rule + the per-finding `code`/`class` source
list: built-in → CNL §16; contradictions → `governance.contradiction`; custom `check rule` →
`CNL-SCHEMA-RULE`); §15.1 validate-result bullet (codes drawn from the appropriate catalog, not §17;
ordering by each diagnostic's class precedence then §15.2 total order); §17.2 (new
`governance.contradiction` entry); §17.1 rider; §19.25 closing note (the one §17.2 code without a
query-text row is `governance.contradiction`, verified by a validate base-fixture).

### S3-002 — validate capability level: read_only (one consistent answer)

**Defect:** The §2.1 table placed `validate` at the `reasoning` level (with the keyword-alone MUST
forcing a `read_only` processor to reject it), while §14 line 1703 and the §2.1 `read_only` row said
`validate` runs at any level. Two conflicting level requirements for one keyword.

**Fix (adopted: validate requires `read_only`):** `validate` is read-only — it observes, never mutates —
so it runs at the `read_only` floor and is available at every level above. `reasoning` adds only
`derive`.

**Sites edited:** §2.1 table — `read_only` row now lists `validate` (the one governed statement that
mutates nothing); `reasoning` row now lists only `derive` (with an explicit note that `validate` is not
added there). §2.1 MUST paragraph — the keyword→level map is spelled out: `read` and `validate` require
`read_only`; the five mutations require `mutating`; `derive` requires `reasoning`.

### S3-003 — negative example cited undefined `syntax.missing`

**Defect:** §10.8 annotated a missing `into` clause with `# syntax.missing`, which is not a §17.2 code.

**Fix:** Replaced with `# syntax.unexpected_token` (the parser reaches `end supersede` where the
non-optional `into-clause`, §20.6, is required). The trailing prose ("a grammar non-parse because
`into-clause` is non-optional in §20.6") is unchanged and now consistent. The parallel
clause-presence examples (§11/§12/§13) already use `syntax.unexpected_token`.

### S3-004 — `governance.noncanonical_provenance` unreachable on input; removed

**Defect:** `noncanonical_provenance` was defined for an engine-materialized provenance field present in
non-canonical form, with a §19.25 example "a hand-authored non-canonical `derivation.query`." But an
author cannot supply `derivation.query` at all (it is author-forbidden), so that example is actually
`author_forbidden_field`; the engine always materializes the field canonically. The code was
defined-but-unreachable and its own example fired a different code.

**Fix (adopted option a — delete as subsumed):** Removed `governance.noncanonical_provenance` from the
§17.2 catalog, the §17.1 rider, and its §19.25 row. The `author_forbidden_field` entry now explicitly
states it subsumes every author attempt to supply an engine provenance field, including a hand-authored
or non-canonical `derivation.query`. A stored base record whose already-present engine field is found
non-canonical is a `validate` `seals`/`schema` base-integrity finding (CNL §16 code), not a §17
input-malformation rejection — so no separate input code is reachable. The §19.25
`author_forbidden_field` row was broadened to include "any author-supplied `derivation.query`."

### S3-005 — non-fully-qualified path mapped to one class (binding)

**Defect:** §6.2 said a bare `f.state` etc. "is a `binding`/`syntax` error" — a contradictory dual-class
mapping; §7.1 and §17.2 (`binding.fully_qualified_required`) say one class (binding).

**Fix:** §6.2 now reads "is a `binding` error — `binding.fully_qualified_required` (§17.2)", with a note
that these paths are grammatically well-formed (they parse), so the violation is decidable only at the
binding stage, never at syntax; the "/syntax" alternative is dropped.

### S5-01 — function-call arity: new code `type.function_arity` + the arity rule

**Defect:** The generic `function-call` production admits any argument count; the spec said arity is
"enforced by the §17 static rules" but §17.2 had **no** general function-arity code (only
comparator-scoped `comparator_arity` and value-scoped `function_domain`). Calls like `count(a, b)`,
`degree(node)`, `exists_path(a, b)`, `date_of()` parsed with no defined rejection.

**Fix:** Added `type.function_arity` (type rank). Stated the exact required argument count for every
catalog function, and that any other count is `type.function_arity` (distinct from `function_domain`,
which is a wrong **value** at the right count; `concat` with fewer than two arguments stays its one
count-shaped `function_domain` rule). Fixed the `degree(none)` shorthand to the full two-argument
`degree(none, <dir>)` everywhere (`dir` is mandatory — there is no one-argument `degree`).

**New §17.2 catalog text (type class):**
> `type.function_arity` — a closed-catalog function called with an argument count outside its fixed
> signature (§7.4): the single-argument functions (`count`, `count_distinct`, `sum`, `avg`, `min`,
> `max`, `any_true`, `all_true`, `collect`, `year`, `month`, `day`, `date_of`, `age`, `lower`, `upper`,
> `length`, `round`, `abs`, `resolve`) take exactly 1; `duration_between`/`degree` take exactly 2
> (`degree`'s `dir` is mandatory); `substring`/`exists_path` take exactly 3; `concat` takes 2 or more.
> Distinct from `function_domain` (wrong value at the right count).

**Sites edited:** §7.4 (new "Argument-count (arity) rule" paragraph after the `function-call` production,
pinning every count); §7.5 / §7.6 / §23.2 / §23.3 (`degree(none)` → `degree(none, <dir>)`; `degree`'s
`dir` is mandatory, a one-argument `degree(node)` is `type.function_arity`); §17.2 (new entry); §17.1
rider (`function_arity` at type); §19.25 table (new row: `degree(f)`).

---

## CLUSTER B — Supersede + temporal check vs CNL
Findings: S6-01 (critical), S1-002.

### S6-01 (critical) — supersede marks the predecessor only when the successor is canonical

**Defect:** §10.4 unconditionally set each predecessor's `status.state` to `superseded` (plus
`superseded_by`, `superseded_at`, lifecycle append) at statement execution — even when the successor
enters a reviewing state (the normal `with new ... status: proposed` case, §19.14). This contradicts
CNL §12.4 (only a `sym(canonical)` superseder marks `X` superseded and sets `superseded_at` to the
instant the superseder reached canonical) and CNL §12.6 (a reviewing-state superseder "does not exclude
X"). It was also internally inconsistent: it set state `superseded` "now" while pinning `superseded_at`
to "the instant the successor reached canonical" — an instant that never occurs while the successor is
merely proposed.

**Fix:** Conditioned the predecessor mutation on the successor being/becoming canonical. The `supersede`
operation **always** records `S.status.supersedes` (the authoritative link) at execution; the
predecessor's superseded-marking is **contingent** on `S` being `canonical`.

**Rewritten §10.4 bullet 2 (the predecessor bullet), two cases:**
> - `S` enters a reviewing state (the normal `with new` case): each predecessor stays `canonical` in
>   both stored `status.state` and effective-view membership; `superseded_by` and `superseded_at` are
>   not yet set, and no `superseded` lifecycle transition is appended. The recorded `S.status.supersedes`
>   link is the only governance written now. (CNL §12.6: a reviewing-state superseder removes nothing
>   from current truth.)
> - `S` is `canonical` (the `with` form, or the later transition of a reviewing `S` to canonical): each
>   predecessor's mutable `status` changes — `state` → `superseded`, `superseded_by` gains `S`,
>   `superseded_at` set to the supersession event instant (equal to the instant `S` reached canonical),
>   lifecycle `superseded` transition appended where a `lifecycle` is present. Materialized at the
>   instant `S` is canonical, not at supersede execution.

**Also edited:** the §10.4 `by`/`at`/`reason` bullet (the `at`/`superseded_at` instant is the
supersession event when `S` is canonical at execution; otherwise materialized at the successor's later
canonical arrival, CNL §12.4); the §12.3 situation table "Resulting state" cell for `supersede`
("predecessor → superseded only when the successor reaches canonical; otherwise stays canonical until
then"); §19.14 prose (`@fact:dubai-residence` stays canonical and effective until
`@fact:residence-marina` is transitioned to canonical, at which point the predecessor is marked
superseded and `superseded_at` set to that canonical-arrival instant). The §6.6 / §10.4 monotonicity
sentences ("a `with new` successor that reaches `canonical`") were already consistent and are unchanged.

### S1-002 — deleted the unsound `recorded_at` monotonicity temporal-check clause

**Defect:** §14.2 `temporal` check included "a `recorded_at` after a successor's `recorded_at`." CNL
imposes **no** such monotonicity (CNL §10: `recorded_at` is optional, author-supplied-or-ABSENT, and a
`supersedes` link places no obligation on it); the transaction-time end is the supersession-side
`status.superseded_at`, checked by `supersession`. "successor" was undefined for the temporal check.

**Fix:** Deleted the clause (and its ABSENT-exclusion sentence). The §14.2 `temporal` row now reads:
> `valid_to` strictly before `valid_from` (the interval-inversion check), and the episode-event
> inversion `occurred_until` strictly before `occurred_at` (CNL §10) — the only temporal-interval
> inversions. There is no `recorded_at` monotonicity check: CNL imposes no predecessor/successor
> `recorded_at` ordering, and the transaction-time end of a record is `status.superseded_at`, checked by
> `supersession`, not `temporal`.

Diagnostic code for the temporal check: `CNL-TEMPORAL-INTERVAL` (the CNL interval-inversion code).

---

## CLUSTER C — Totality
Findings: S2-01, S2-03, S2-04, S2-06, S5-04.

### S2-01 — `group by` a none-valued key forms one distinct `none` partition

**Site:** §8.5 (`group by` bullet), mirrored in §7.4.2 and §19.7.

**Rule (now in §8.5):**
> A group-by key path that resolves to `none` forms a single distinct `none` partition. Group keys are
> compared under §16.2 canonical-JSON equality, where `none` is the JSON `null` value (CNL §13.4 rule 6,
> a value — not a missing comparand), so all `none`-keyed rows collapse into one `none` group, and a
> `none`-keyed row is never dropped (the §7.4.2 `none`-skipping applies to aggregate inputs, not group
> keys). A multi-key `group by` partitions by the tuple of resolved key values, with `none` admitted in
> any position.

§7.4.2 carries the brief mirror (skip applies to inputs, not keys). §19.7 (polarity histogram) gains a
positive note: a polarity-absent preference forms one `none`-keyed row, not dropped.

### S2-03 — avg precision stated as 34 SIGNIFICANT digits, worked example fixed

**Defect:** §7.4.2 / §23.3 normatively say "34 significant digits" but the only worked example
(`avg([1,0,0]) = 1/3`) annotated "34 fraction digits" — divergent for any quotient with an integer part.

**Fix:** Both worked sites (§7.4.2 note, §23.3 `avg` paragraph) now (a) clarify that for 1/3 the 34
significant digits **equal** 34 fraction digits (no integer part), and (b) add a second worked example
with an integer part: `avg([int(10), int(0), int(0)]) = 10/3 → dec(3.333…)` with **33** fraction digits
(the leading `3` before the point consumes one of the 34 significant digits), explicitly ruling out the
scale-34 reading. Verified digit counts: `0.333…` = 34 threes (34 significant); `3.333…` = 33 fraction
threes (34 significant).

### S2-04 — date vs ts: equals is type-aware (never equal); ordered comparators widen (already)

**Defect:** `date(d) at_most ts(d-00:00:00Z)` and `at_least` are both true (order-equal via widening),
yet `date equals ts` is false — an unreconciled surprise, undocumented.

**Fix (the spec keeps widening for ordered comparators; type-aware for equals):** Added a one-line note
to the `equals` row in §7.2 and §24 paralleling the existing int/dec note:
> A `date` is never `equals` a `ts`, even when order-equal under the ordered comparators: their
> canonical projections are distinct byte sequences (a date string vs a UTC timestamp string, §16.1), so
> `equals` is type-aware. To compare a `ts` to a `date` by day, project with `date_of(...)` first.

No behavioral change: ordered comparators already widen (§6.5 — a `date` widens to `T00:00:00Z`, a `ts`
normalizes to UTC); that choice is retained and now stated alongside the type-aware `equals`.

### S2-06 — list membership with a none element defined (distinct from a none operand)

**Defect:** `x in [ sym(a), none ]` and `f.core.tags contains none` left undefined whether a `none`
**element** raises `none_operand`, is skipped, or matches.

**Fix:** §7.5 (and the §7.2 `in` row) now distinguish operand from element:
> List membership is canonical-JSON element equality over the §16.2 substrate (where `none` is the JSON
> `null` value), NOT the §7.5-guarded `equals` comparator. A `none` element of the right-hand list is a
> comparable value, raises no `none_operand` error, never matches a non-`none` operand, and matches only
> a `none`-valued operand. A `none` OPERAND itself (`x in none`, `contains none`, or a `none` left
> operand) is `none_operand` (the left-operand `none` is named first by §17.1 precedence within type).

Conformance examples added inline: `sym(a) in [ sym(a), none ]` → `bool(true)`;
`sym(z) in [ sym(a), none ]` → `bool(false)`.

### S5-04 — contradictions overlap predicate defined for open/absent bounds

**Defect:** §14.2 `contradictions` cites "overlapping valid-time (§6.5)" but §6.5 defined only point
travel, not interval overlap; open/absent bounds and shared endpoints were left to the implementation.

**Fix:** Defined the predicate **once** in §6.5, referenced by §14.2:
> Two records' validity intervals overlap iff `max(A.valid_from, B.valid_from)` is strictly less than
> `min(A.valid_to, B.valid_to)`, where an absent `valid_from` = -∞ and a `valid_to` that is `none` or
> absent = +∞. Strict `<` (half-open `[from, to)`), so intervals sharing only an endpoint do not overlap;
> two fully-unbounded records overlap with everything. Consistent with the §6.5 half-open point-travel
> rule.

§14.2 `contradictions` now reads "with overlapping valid-time (the interval-overlap predicate of §6.5)."

---

## CLUSTER D — E / time-travel / round-trip
Findings: S5-02, S6-02.

### S5-02 — omitted valid_at/recorded_at stays SYMBOLIC in the AST (E-independent)

**Defect:** §6.5 / §8.1 / §16.1 said an omitted travel clause normalizes to a **concrete** `E`-resolved
instant in the canonical AST — baking `E` into the statement sub-AST, breaking the §4.6/§16.1
"text → AST → text identity for any E" guarantee and making seals E-dependent.

**Fix:** The omitted clause normalizes to the **symbolic** node `{ "instant": "now" }` (already defined
at §16.1), byte-identical to an explicit `valid_at now` / `recorded_at now`, resolved to `E` only at
evaluation.

**Sites edited:** §6.5 (omitted `valid_at`/`recorded_at` → `{ "instant": "now" }`, never an
`E`-resolved `ts`; sub-AST stays E-independent; `parse(print(A)) == A` for any E); §8.1
materialized-defaults bullet (same); §16.1 read-block comments (lines: "omitted normalizes to the
symbolic `{"instant":"now"}`") and the §16.1 always-present paragraph (symbolic materialized form, not
an E-resolved concrete `ts`). The §4.6/§16.1 line-1939 E-independence guarantee is now honored, not
retracted.

### S6-02 — removed the phantom `observed_at` E-default; E's default stated precisely

**Defect:** §4.6 asserted "Every field that CNL defines as defaulting to 'the current instant' resolves
to E ... a defaulted `observed_at` is E" and listed `observed_at` in the time-bearing stamp predicate.
CNL defines **no** current-instant default: `observed_at` (like `valid_from`/`valid_to`/`recorded_at`)
is author-supplied-or-ABSENT (CNL §8.5, §10), never substituted. This made §19.13 self-contradictory
(it omits `observed_at`, so by the bad rule it would be time-bearing, yet is declared not).

**Fix:** Removed `observed_at` from the E-defaulting set everywhere. The only E-defaulting constructs are
(1) the explicit barewords `now`/`today`/`age(t)`, and (2) a `derive`'s engine-materialized
`provenance.at = E` (the one genuine CQL-add). `now = E`, `today = UTC date of E`, `age` measured to E.

**Sites edited:** §4.6 closed-E-default rule (rewritten: CNL defines no current-instant core default;
`observed_at`/`valid_from`/`valid_to`/`recorded_at` are authored-or-ABSENT); §4.6 time-bearing
predicate (the one E-defaulting stamp is a `derive`'s `provenance.at`; omitting `observed_at` etc. does
not make a mutation time-bearing); §6.6 closed-E-default rule (same); §19 preamble (stamp list updated);
§19.13 prose (explicitly: carries no `temporal` block, omitting `observed_at`/`recorded_at`/`valid_from`/
`valid_to` does not make it time-bearing; `provenance.at` authored on an assert, engine-materialized to E
only on a derive — so no `%at`). §19.13 remains parse-valid (no `%at`, unchanged body).

---

## CLUSTER E — Regex injection safety
Finding: S5-03.

**Defect:** The spec said the `matches` right operand `r` "is a string literal," yet the general
right-operand grammar admits a `$param`, and §18.3 evaluates "its right operand as a regular
expression." Whether `f.x matches $pattern` is forbidden or permitted-with-re-check was unspecified —
a ReDoS / case-fold injection hole on the documented untrusted-value channel (parameters, §18.1).

**Fix (adopted: permit `$param`, re-check at bind time):** The `matches` operand `r` is a string literal
**or** a `$param` bound to a string; the full §18.3 RE2-subset check (no backreference, no lookaround,
no `(?i)`, no `\p{…}`, size bound) is enforced at compile time before evaluation — at the regex-literal
site for a literal, or at **param-bind time** for a `$param`, **identically**. A `$param` regex is
compiled and bounded exactly like a literal (no ReDoS). Added code `type.parameter_regex` for a bound
regex violating the subset.

**New §17.2 catalog text (type class):**
> `type.parameter_regex` — a `$param` bound to a string used as a `matches` regex whose value violates
> the §18.3 RE2-subset (a backreference, lookaround, `(?i)`, `\p{…}`, or an over-size pattern), detected
> when the full §18.3 check is re-run on the bound value at bind time — the param-bind-time analogue of
> the literal-site `syntax` rejection. (A correctly-typed string with a forbidden construct is not caught
> by `parameter_type`, which checks type only — hence this distinct code.)

**Sites edited:** §7.2 `matches` row and §24 `matches` row ("a string literal or a `$param` bound to a
string; subset enforced at compile time at the literal site or at param-bind time, identically; a
forbidden bound regex is `type.parameter_regex`"); §18.3 (the bind-time re-check paragraph, explicit
ReDoS/case-fold closure for parameterized matches; non-string operand is `comparator_domain`, non-string
`$param` is `parameter_type`); §17.2 (new entry); §17.1 rider (`parameter_regex` at type); §19.25 table
(new row: `$re` bound to `"(?i)abc"`).

---

## CLUSTER F — Digest pin form
Finding: S4-crossref-01.

**Defect:** CQL §3.1 rendered its CLC digest as the bare `sha256:<hex>` and claimed it uses "the same
digest discipline CNL uses ... exactly as shown," but CNL's `cql_pin` canonical string form is the
**tagged** `sha256:nfc-lf:<hex>` (CNL §7.2.1, §11.5), and CNL's form-check
(`CNL-SCHEMA-CQL-PIN-FORM`) rejects a tagless pin. The "same ... exactly as shown" identity was false.

**Fix (adopted option b — match CNL's tagged form, making the symmetry claim true):** Re-rendered the
§3.1 digest as `sha256:nfc-lf:5d5a7c5e…` and stated the canonical string form is
`sha256:nfc-lf:<hex>` — prefixing both the algorithm (`sha256`) and the normalization tag (`nfc-lf`),
byte-for-byte the surface CNL's `cql_pin` form-check requires, so a value emitted in either direction is
accepted by the other's form-check. The two pins differ only in **which** spec's bytes they hash, never
in the string form. The underlying hash (SHA-256 over NFC+LF-normalized opaque bytes) was already
identical and is unchanged.

**Site edited:** §3.1 (the digest literal and the discipline sentence). The single digest literal in the
file is now the tagged form; all other references point to "the §3.1 pinned digest" abstractly and are
unaffected (`version.clc_digest_mismatch` unchanged).

---

## Cross-cutting verification performed

- `grep` confirms **zero** remaining: `syntax.missing` (the undefined code), `noncanonical_provenance`
  (deleted everywhere — catalog, rider, §19.25), the `binding`/`syntax` dual-class phrase, and "recorded_at
  after a successor" (the deleted temporal clause).
- New codes present and consistent across all their sites: `governance.illegal_entry_state` (10 sites:
  §9.2 ×2, §10.3, §13.1(c), §13.7, §17.2, §17.1 rider, §9.7 example, §19.25), `type.function_arity`
  (6 sites), `type.parameter_regex` (6 sites), `governance.contradiction` (6 sites).
- §17.1 still says **eleven** error classes (the four new codes are sub-codes of existing classes
  governance/type; no new class). The precedence chain is unchanged.
- §17.2 governance order = §19.25 governance order (illegal_entry_state after curation_gate;
  contradiction is the validate-only code with no §19.25 query-text row, explained in the closing note).
- §14.2 check table is well-formed (3 columns); each check row names its diagnostic code(s); CNL code
  names (`CNL-TEMPORAL-INTERVAL`, `CNL-INTEGRITY-SEAL-MISMATCH`/`-FORM`, `CNL-GOVERNANCE-SUPERSEDE-CYCLE`,
  `CNL-GOVERNANCE-TRANSITION-ORIGIN`, `CNL-REFERENCE-DANGLING`/`-UNRESOLVED-BASE`, `CNL-SCHEMA-*`)
  verified present in CNL §16.
- `avg` worked digit counts verified: `dec(0.333…)` = 34 fraction threes (34 significant);
  `dec(3.333…)` = 33 fraction threes (34 significant).
- §3.1 digest literal now `sha256:nfc-lf:<hex>`, byte-matching CNL's `cql_pin` form-check.
- Code-fence parity intact (274 fences, even); every touched example block is parse-valid (only comment
  annotations and prose changed; no parse-relevant token altered). §19.13 remains parse-valid with no
  `%at`; §19.14 body unchanged (prose-only fix).

## Out of scope / handed off

- The `build/cql/part-NN.md` pre-assembly fragments are a stale build snapshot owned by the assembly
  step; edits are applied to the assembled `canon-query-language-spec-v1.1.md` only, paralleling
  RESOLUTIONS-CQLSEM1. No CNL file edit is required by this round (CNL §12.4/§12.6, §8.5/§10, §16, and
  the `cql_pin` `sha256:nfc-lf:<hex>` form are the authoritative source CQL was reconciled **to**, all
  already present in CNL/1.1).
