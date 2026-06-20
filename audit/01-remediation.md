# CQL — Remediation Plan

**28 remediation items** — 3 critical, 20 major, 5 minor.

> After remediation, CQL ships exactly ONE authored surface syntax with no parallel/compact/v2 dialect, no sugar keywords, and no dual statement forms; density is delegated to an external non-authored codec over the §16 AST. The remediation removes every self-admitted "exactly-one-way" relaxation (is_one_of alias, reject/retract sugar, inline boolean precedence form, single-line transition, bare end, optional ;/trailing comma, dual filter/group surface) and the bare-vs-qualified path duality, collapsing each to a single canonical surface that equals its AST projection. It closes the hard prose/grammar contradictions a reference implementer would otherwise resolve divergently: the retract-from-canonical legal-move conflict, the missing produced-id template grammar (which made multi-row derive ungrammatical), the return-shape silent-drop, the return-alias optional/required mismatch, the read clause-order grammar under-constraint, the comparator-arity under-constraint, the empty-block totality gap, and the three diverging keyword enumerations. It pins the previously-undefined or implementation-defined semantics that two model families would fill differently: temporal date/timestamp coercion and timezone normalization, integer/decimal unification, interpolation string-form, module execution/atomicity, result row-ordering, and a bounded regex subset. It hardens the spec into a buildable reference validator by promoting the error model to a closed enumerated catalog with stable codes and mandatory limits, and by pinning the literal lexis / canonicalization that was silently delegated to the companion CNL. Several fixes (trailing comma, mandatory end label, version grammar, bare-path policy, self-typing literals) MUST be mirrored in CNL to keep the "identical to CNL" contracts true; those CNL ripples and a small number of genuine product decisions are surfaced as open questions. The post-remediation spec is self-contained, internally consistent, single-encoding, total/deterministic, resource-bounded, and mechanically validatable — satisfying the full L1–L14 and H1–H10 rubric except where an open question must first be resolved by the user.

---

## Items

### R1 — Delete the parallel compact/v2 encoding promise — ship exactly one surface syntax  
**Severity:** critical  |  **Location:** §0 line 19; §1.2 line 41; §1.3 lines 43-49 (whole subsection); §4.2 line 118 parenthetical; §16 line 744 framing  |  **Criteria:** L1, H6, H4

**Decision.** Remove every reference to a second authored surface form. This merges all v2/compact findings (F1 D1, F1 D2, F1 D5, CQL-01 D6, CQL-V2-DUAL).

**Change.** 1) §0 line 19: delete the sentence beginning "A separate, more token-efficient compact form ... is planned but is not specified here (§1.3)." 2) §1.2 line 41: delete the bullet "This (verbose) form ... Minimizing tokens is the aim of the planned compact form (§1.3), not of the syntax specified here." 3) §1.3: delete the entire subsection body (lines 45-49) and retitle the heading from "Optimization target and the planned compact form" to "Optimization target"; replace with one paragraph: "CQL has exactly one surface syntax: this verbose form. Every verbose choice (spelled-out clause keywords, named comparators, labeled `end`, named operands) buys zero ambiguity and first-encounter reliability rather than minimizing tokens. Where token density is ever needed, it is produced by an external, non-authored codec over the canonical query AST (§16); there is no compact, abbreviated, or v2 dialect that a model authors or reads." 4) §4.2 line 118: delete the parenthetical "(The planned compact form of §1.3 ...)". 5) §16 line 744: keep the anti-lock-in AST sentence but strike any wording implying the AST serves two surface forms. 6) Reword residual self-descriptions of CQL as "the verbose form" (§0 line 19, §1.1 goal-1 "This is what the verbose form (§1.3) optimizes for", §1.2, glossary) to simply "CQL".

**Rationale.** L1 and H6 name "parallel v2/compact dialect" verbatim as a fail. The promise is normative prose enumerating exactly what v2 abbreviates (clause-keyword length, end labels, connectives), giving an SQL/Cypher-primed in-context model a foothold to emit half-compacted output believing it conforms. Density must come from a non-authored external codec, never a second surface the model writes.

---

### R10 — Add the produced-id template grammar so multi-row derive is parseable  
**Severity:** critical  |  **Location:** §13 line 673; §19.12 line 999; §20 produce production line 1176; §13 line 671; §17 line 793  |  **Criteria:** H7, H1, H2, L9, H5

**Decision.** Define an explicit `produce-id` template production with brace slots and re-validation, since the REQUIRED multi-row mechanism is currently ungrammatical (a `ref` cannot contain `{`/`}`). Merges F2 (D2), F4 (D3), CQL-DERIVE-TEMPLATE-UNDEF (D4), CQL-10 (D6).

**Change.** 1) §20: replace `produce = "produce" , ws , ref , nl , ...` with `produce = "produce" , ws , produce-id , nl , core-member , { core-member } , end("produce") ;` and add `produce-id = "@" , [ local-id , "::" ] , symbol , ":" , id-template ; id-template = id-seg , { id-seg } ; id-seg = local-id-char | "{" , path , "}" ;` where `local-id-char` is the CNL `local-id` class. 2) §13 line 673: state normatively that the produced id MUST contain at least one `{<path>}` slot rooted at a `from`-bound variable (promote SHOULD to MUST so the duplicate condition is locally decidable from the produce statement alone); each slot is resolved per source row to the canonical string form of the path (per R12) before the id is concatenated and re-validated against `local-id`. 3) Re-validation failure (resolved id contains illegal chars) is a new enumerated error (e.g. `produced-id`/`invalid-id`), distinct from `duplicate`; add to §17. 4) Fix §19.12 line 999 to use a slot that resolves to a legal local-id (e.g. `produce @fact:has-sibling-{r.content.from.id}` per R12).

**Rationale.** §13 makes a `{<path>}` slot effectively mandatory for the common multi-row derive, and two worked examples emit brace-bearing produced ids, yet the grammar requires a bare `ref` with no brace in its char class — so the only permitted form for the typical derive does not parse (H7), and the feature is simultaneously required and undefined (H1/H2). Promoting the slot to MUST makes well-formedness decidable from the produce statement alone (L9), removing the non-local row-count dependency.

---

### R23 — Pin self-typing literal lexis, number/temporal canonical forms, and Unicode normalization in-document (or version-pin CNL)  
**Severity:** critical  |  **Location:** §3 lines 84-90; §5.5 line 177; §16.2 line 772; §20 line 1063/1201; §7.2; §24  |  **Criteria:** L5, H4, H6, H2, L6

**Decision.** Make CQL self-contained for soundness: restate inline the literal disambiguation precedence and quoting rule, pin number/temporal/Unicode canonical forms in §16.2, and either bind a content-hashed CNL version or keep CNL as the single authoritative lexis source (NOT a divergent second copy). Merges CQL-COMPLETE-1, CQL-COERCE-CONF, CQL-TZ-INSTANT-COMPARE, CQL-08 (D6), CQL-09 (D6 equals part). This is the highest-leverage soundness cluster but several sub-decisions need the OQ resolutions.

**Change.** 1) Unicode/number canonicalization (CQL-owned, do now): §16.2 line 772 — change "shortest round-trip numbers" to a precise rule and add the normalization form: "UTF-8, NFC, LF, lexicographically sorted keys; numbers in shortest round-trip decimal with no leading `+`, no leading zeros, no trailing `.0`; equality/seal/dedup are defined over the NFC-normalized canonical bytes." 2) Self-typing literals (L5): in §5.5, restate inline (not by deferral) the full literal disambiguation precedence order and the rule "anything textual that is not a controlled token MUST be quoted," and add positive/negative example pairs proving `"true"`, `"08"`, `"2025-01-01"`, `"22:22"`, and a 20-digit id string are carried as strings only when quoted; add a `type` error so a schema-typed field receiving a bare ISO token is a defined rejection, never a silent coercion. 3) Number type unification (resolve the equals/at_least int-vs-decimal ambiguity in the unification direction matching CNL line 170 / C14N `.0`-stripping): state in §7.2/§24 "There is one numeric type `number`; `integer`/`decimal` are lexical spellings of the same type. `1` and `1.0` are the same value; `number <comparator> number` is never a `type` error regardless of spelling. The Appendix C mixed-type `type` error applies only across distinct types (number/timestamp/date/duration/string)." Add to §24 line 1404 the equals rule for differing types. 4) Temporal normalization (CQL-owned, §6.5): add "Every `timestamp` normalizes to UTC before comparison; a `date` operand widens to the `T00:00:00Z` instant of that date; `now` = current UTC instant, `today` = current UTC date widened likewise. `date`↔`timestamp` order comparison is therefore well-typed; only category mixes that are not both instants (instant-vs-duration, number-vs-string) are `type` errors." Amend §24 line 1405 accordingly and add a negative example. 5) CNL dependency (H6): in §2/§3 add "Conforming CQL processing REQUIRES CNL/1.0 (content hash <…>) supplied in-context; CNL is the single authoritative source for scalar lexis (§4.2/§20) and C14N (§13.4). Any restated lexis here is informative; CNL governs on conflict." Version-pin every `(CNL §…)` citation.

**Rationale.** §5.5/§20/§16.2 delegated all scalar lexis, number canonical form, Unicode normalization, and timestamp grammar to the companion CNL while §3 claims the document "stands alone" (H6 self-containment failure). Type-from-spelling is the YAML/Norway/snowflake root cause (L5). The int-vs-decimal boundary for `equals`/`at_least` was contradictory (number-as-one-type vs Appendix C "mixed-type is a type error"), and timezone/date-vs-timestamp coercion was undefined — two model families diverge silently (H2/L6). Pinning these makes equality, sealing, and time-travel deterministic (H4).

---

### R2 — Remove is_one_of — `in` is the single membership comparator  
**Severity:** major  |  **Location:** §7.2 line 282; §24 Appendix C line 1411; §20 grammar comparator line 1127; §21.2 cheat-sheet line 1247; §22 Appendix A line 1365; §21.3 example line 1282  |  **Criteria:** L1, H10

**Decision.** Delete is_one_of everywhere; route all symbol-enum membership through `in`. `in` is typed "any vs list" and fully subsumes symbol-vs-list, so no expressiveness is lost. Merges F2 (D1), F7 (D2), CQL-05 (D6).

**Change.** 1) §7.2 line 282: delete the `is_one_of` row. 2) §24 line 1411: delete the `is_one_of` row. 3) §20 line 1127: remove `"is_one_of" |` from the `comparator` production. 4) §21.2 line 1247: remove `is_one_of` from the "the ONLY ones" comparator list. 5) §22 line 1365: remove `is_one_of` from the Comparators list. 6) §21.3 line 1282: rewrite `p.content.polarity is_one_of [ loves, likes ]` to `p.content.polarity in [ loves, likes ]`. Optionally add a one-line note under the `in` row: "list membership covers symbol enums."

**Rationale.** The spec literally labels is_one_of an "alias of `in`" with the rationale "reads naturally for enums" — an L1 alias plus an H10 human-readability justification. Two surface forms for one membership operation fragment the corpus and defeat the round-trip self-check (different `op` value in the AST).

---

### R3 — Collapse reject/retract sugar into one withdrawal statement with a required machine-visible cause  
**Severity:** major  |  **Location:** §11.2 line 592; §12 lines 606-616; §12.1 lines 618-628; §11.1 line 581; §16.1 line 766; §17 line 792; §21.2 line 1265; §21.5 line 1346  |  **Criteria:** L1, H2, H6, L8

**Decision.** Eliminate `reject` and `retract` as separate sugar keywords and forbid bare `transition ... to rejected`. Express all withdrawals as one statement carrying a REQUIRED enumerated cause, so the reviewed-vs-erroneous distinction is a first-class operand rather than author intent or a non-canonical `sugar` tag. Merges F3 (D1), F2 (D5), CQL-06 (D6). Preferred over keeping two keywords because the verdicts show the distinction is currently machine-invisible (identical resulting state) and unenforceable.

**Change.** 1) Replace `reject` (§11.2) and `retract` (§12) with a single statement: `withdraw @id by @agent:x at <instant> cause: <not_accepted|erroneous> reason "..." end withdraw`, where `cause` is a REQUIRED closed enum (no default) and `reason` REQUIRED. 2) §11.1 line 581: make `rejected` reachable ONLY via `withdraw` (never via bare `transition`); add to the legal-move rule that `rejected` is reachable from reviewing states for `cause not_accepted` AND from `canonical` for `cause erroneous` (this also resolves R4). 3) §16.1 line 766: emit AST `{ "statement": "withdraw", "target": ..., "cause": "erroneous|not_accepted", "by":..., "at":..., "reason":... }` with NO `sugar` field, so equal-meaning withdrawals canonicalize byte-identically (restores §16.2). 4) §12.1 table: keep the three-notion table but map the erroneous-vs-not-accepted split to the `cause` enum value, deleting the "implementer's responsibility"/intent language. 5) §22 reserved words: remove `reject`/`retract`, add `withdraw` and `cause`. 6) §20: replace the `reject`/`retract` productions with a `withdraw` production. 7) Update §21.2 line 1265, §21.4 line 1334, §21.5 line 1346 prose from "reject/retract" to "withdraw". 8) Grammar/error catalog: an illegal (source-state, cause) pair is a `governance` error.

**Rationale.** Three surfaces (`transition...to rejected`, `reject`, `retract`) reach the identical state `rejected`; the spec calls two of them "sugar" by name (L1 fail). The distinction lived only in author intent and a semantically-inert AST `sugar` tag (H2/H6). A single statement with a required enumerated cause makes the distinction total, machine-checkable, and single-surface.

---

### R4 — Resolve the retract/reject-from-canonical legal-move contradiction  
**Severity:** major  |  **Location:** §11.1 line 581; §12 line 608; §12.1 line 625; §17 line 792  |  **Criteria:** H2, H6, H9

**Decision.** Make the withdrawal of an already-canonical erroneous record an explicitly legal move, gated by cause, instead of a prose-vs-table contradiction. Folded into R3's withdraw statement but called out separately because it is a distinct hard contradiction (F3 D2).

**Change.** In §11.1 line 581, state the complete rule once: "`rejected` is reachable (a) from any reviewing state (submitted/waiting_room/proposed) via `withdraw` with `cause not_accepted`; and (b) from `canonical` via `withdraw` with `cause erroneous`. `rejected` is NOT reachable via bare `transition`. `superseded` is reachable only via `supersede`. Any other move to `rejected` is a `governance` error." Add to the §17 `governance` examples: "withdraw from an ineligible state for the given cause."

**Rationale.** Today §12 says retract may apply to any non-terminal state (which includes `canonical`) and §12.1 recommends it for an already-recorded mistaken extraction, but §11.1's legal-move table makes `rejected` reachable only from reviewing states — so withdrawing a canonical erroneous claim is simultaneously recommended and a `governance` error. Two implementers diverge (H6/H2). Routing canonical-record errors to `supersede` (an alternative the verdict rejected) would mis-model an error as legitimate evolved knowledge.

---

### R5 — Delete the single-line transition form — one multi-line transition only  
**Severity:** major  |  **Location:** §11.1 lines 584-588; §20 grammar lines 1161-1163  |  **Criteria:** L1, L8, L4, H6

**Decision.** Remove the compact single-line `transition` grammar alternative and its prose. Whitespace is inert, so a one-line layout remains achievable without a distinct production. Merges F7 (D1), F3 (D5), CQL-04 (D6).

**Change.** 1) §20 lines 1161-1163: collapse `transition` to a single production: `transition = "transition", ws, ref, ws, "to", ws, lifecycle-state, nl, by-clause, at-clause, [reason-clause], end("transition") ;` (deleting the second alternative). 2) §11.1: delete lines 584-588 (the "A compact single-line form is permitted" paragraph and its example). 3) After applying, confirm §7.3 line 304's claim that the inline/block duplication is "the single notable place CQL relaxes exactly-one-way" — it is removed entirely by R6, so update that sentence too.

**Rationale.** `transition` was the only statement with two grammatical shapes (the spec uses the word "compact"), and the single-line branch could not even carry a `reason` — a feature asymmetry. This is an L1 dual encoding plus L8 optional structure plus L4 (nl-vs-ws selecting the production).

---

### R6 — Make the named-group block form the single boolean surface; delete the inline precedence form  
**Severity:** major  |  **Location:** §7.3 lines 290-304; §7.5 line 320; §14.2 lines 722-723; §16.1 line 757; §20 lines 1114-1121, 1188-1190  |  **Criteria:** L1, L2, L14

**Decision.** Eliminate the inline `and`/`or`/`not`-with-precedence form everywhere (filter, having, check:, where, assert_that). Use only `all{}`/`any{}`/`none{}`/`not{}` groups plus sibling-AND, with a bare single comparison remaining a valid standalone condition. This removes both the dual surface (L1) and the precedence table (L2/L14). Merges F4 (D1), F4 (D5), CQL-02 + CQL-03 (D6).

**Change.** 1) §20: delete `bool-expr`, `bool-or`, `bool-and`, `bool-not`, `bool-atom` (lines 1117-1121) and the §7.3 precedence sentence (line 294). 2) Redefine the `where`/`assert_that` operands in `rule-check` (lines 1189-1190) and the CNL `check:` embedding to take `condition` (= `comparison | group`), not `bool-expr`. 3) Keep `condition = comparison | group` so a single predicate needs no `all{}` wrapper. 4) §16.1 line 757: delete the inline-form AST mapping row. 5) §7.3 line 304: delete the "single notable place CQL relaxes exactly-one-way" admission (no relaxation remains). 6) Update §14.2 prose (lines 722-723) and §21.2 to describe groups only. 7) Allow a group block to be written on one line using its named closer per R7 (e.g. `assert_that all { a b } end all`) so single-line embedded contexts stay expressible.

**Rationale.** The inline form reintroduces an operator-precedence/associativity table (not>and>or) and parenthesized grouping — exactly the non-local, prior-driven inference L2 exists to eliminate and the Python/SQL false-friend L14 bans — and is a second surface for the same boolean meaning (L1). The block form needs no precedence and is self-delimiting.

---

### R7 — Make the identifier-echoing `end <name>` closer mandatory  
**Severity:** major  |  **Location:** §3 line 89; §20 line 1196; §2.2 line 71; §17 line 787; §1 line 15; §21.1 line 1214  |  **Criteria:** L10, L8, H9, H6

**Decision.** Require the labeled closer on every keyword-opened block; a bare or mismatched `end` is a `syntax` error. Merges F5 (D1), F10 (D5), F10 (D3), CQL-12 (D6 end-label part).

**Change.** 1) §20 line 1196: change `end(X) = "end" , [ ws , X ] , nl ;` to `end(X) = "end" , ws , X , nl ;` (verify the now-removed single-line transition in R5 does not re-require an inline form; it does not). 2) §3 line 89: change "`end <name>` ... is RECOMMENDED" to "A block MUST close with `end <name>` where `<name>` repeats the opener; a bare `end` or a mismatched name is a `syntax` error." 3) §2.2 line 71: make "Self-delimited by `end <keyword>`" normative (MUST). 4) §17 line 787: extend the `syntax` row trigger list to "Missing `end`; bare `end` with the label omitted; mismatched `end <name>`." 5) §1 line 15 and §21.1 line 1214 become true as written — no change needed beyond confirming.

**Rationale.** An optional label forfeits the entire named-closer guarantee (L10): a bare `end` closes "the nearest open block" by counting — the context-free counting transformers fail at — and a dropped inner `end` silently rebalances into a different valid tree. The optionality is itself an L8 fail and contradicts the spec's own thrice-stated "blocks close with a labeled end" selling point (H6).

---

### R9 — Mandate one canonical path surface — fully-qualified core/status paths, no bare shortcuts  
**Severity:** major  |  **Location:** §6.2 lines 195-211; §16.1 line 758; §21.1 line 1218; §21.4 line 1340; CNL §15.6  |  **Criteria:** L1, L8, L9, H10

**Decision.** Make the fully-qualified `f.core.…`/`f.status.…` path (plus the universal literals `f.id`, `f.kind`) the SOLE legal spelling; reject bare shortcuts and reject `f.core.kind`/`f.core.id`. Source then equals the canonical AST path with zero precedence reasoning. Merges F6 (D1) and CQL-07 (D6 path part). NOTE: this depends on the CNL decision in R23/OQ.

**Change.** 1) §6.2: delete the "Bare-name resolution rule" (lines 209-211) and the §21.1 line 1218 "Paths normalize" bullet. 2) State: `f.id` and `f.kind` are the only spellings for those two universal fields (`f.core.kind`/`f.core.id` rejected); every other core field MUST be `f.core.<field>` and every status field `f.status.<field>`; bare `f.state`, `f.content.…`, `f.assertion`, `f.confidence` are `binding`/`syntax` errors. 3) Rewrite all CQL examples to fully-qualified form. 4) Update §21.4 line 1340 NORMALIZE guidance (no longer needed for paths). 5) Apply the identical change to CNL (§15.6 `count(self.core.content.tasks)` and every bare path) so the two specs stay consistent. Since surface now equals AST path, the §16.2 round-trip becomes an identity on paths.

**Rationale.** Every core/status field had two surface spellings governed by a self-admitted implicit precedence table (L1/L8), and deciding what a bare segment resolves to requires a remembered priority order plus the negative fact that no core field shares the name — non-local inference (L9). The §6.2 rationale ("short, readable surface") is an H10 human-readability justification. The status/core namespaces are in fact disjoint, so this is pure surface redundancy with a safe single-surface collapse.

---

### R11 — Define string-interpolation precisely: one pass, literal-brace escape, scoped recognition, and transitive untrusted-data rule  
**Severity:** major  |  **Location:** §13 line 671; §18.1 line 806; §19.11 line 649; §19.12 line 1001; §18.4 line 818  |  **Criteria:** H2, H8, L3, H6

**Decision.** Keep a single `string` production but define brace semantics by position with an escape, make interpolation a one-pass literal substitution, and scope the "injection-safe" claim to query-structure only. Merges F12 (D2), F5 (D3), F7 (D5 templating-leak part), CQL-DERIVE-TEMPLATE-UNDEF (D4 string part).

**Change.** 1) §13 line 671: state that `{`/`}` are interpolation delimiters ONLY in a `produce` core-member position and in `produce-id` (R10); everywhere else they are literal characters. Define a literal-brace escape `\{`/`\}`. Interpolation performs exactly ONE substitution pass; a `{` in a resolved value is literal and never re-interpolated. 2) Make an unescaped `{` followed by a path-shaped token in any NON-produce string a hard rejection with a new enumerated error `template_outside_derive` (add to §17); add a negative example (an `assert` whose `assertion:` contains an unescaped `{...}`). 3) §13 line 671 + §18.1 line 806: replace the unqualified "injection-safe" with "safe against query-structure (clause) injection: an interpolated value cannot introduce CQL clauses, comparators, or statements." Add: "An interpolated value MAY be untrusted record content (§18.4); splicing it into a derived `assertion` does not make it trusted — the §18.4 'data, never instructions' rule applies transitively to derived assertions."

**Rationale.** The brace was overloaded (map delimiter / interpolation slot / literal char) with meaning depending on the enclosing statement and no escape, so a literal `{` in a derive assertion was undefined (H2) and non-locally typed (L3). The unqualified "injection-safe" claim conflated "not raw query text" with "not untrusted content," contradicting §18.4 (H8/H6).

---

### R12 — Pin a position-independent canonical string form for interpolated values  
**Severity:** major  |  **Location:** §13 line 671; §16.1 line 760; §16.2 line 772  |  **Criteria:** L5, H2, H4

**Decision.** Define one canonical string form per type for interpolation and forbid interpolating a bare reference directly (require `.id` to get its local-id), so one `{path}` never renders two ways by context. Merges F12 (D2 string-form), CQL-DERIVE-TEMPLATE-UNDEF (D4 string-form), CQL-09 (D6 templating coercion).

**Change.** In §13 (cross-referencing §16.1 line 760 / §16.2 C14N): "Each `{path}` slot is replaced by the canonical string form of its resolved value: string→raw contents; symbol→the symbol; number→shortest round-trip decimal (per C14N); boolean→`true`/`false`; temporal→ISO 8601; reference→its full `@ns:id`. Interpolating a `none`, `list`, `map`, or record value is a `type` error. To embed a reference's bare local-id (e.g. in a produced id), use `<path>.id`." Rewrite §19.12 produced-id to `{r.content.from.id}` and keep the assertion's full-ref interpolation.

**Rationale.** "String form of the resolved path" was undefined for refs/none/decimals/lists, so two model families render a ref into both the human assertion and the machine id differently — non-deterministic node identity (L5/H2). A position-dependent rule (bare id in id slot, full ref in assertion) would just relocate the ambiguity; a single canonical form per type plus an explicit `.id` accessor removes it.

---

### R13 — Encode read clause order and binding multiplicity in the grammar  
**Severity:** major  |  **Location:** §20 read production lines 1074-1093; §8.1 lines 330-348; §8.3 line 400; §17 line 787  |  **Criteria:** H1, H6, H9, L12

**Decision.** Rewrite the `read` grammar to enforce the §8.1 order (match* then start? then follow*), preserving "at least one of match OR start" so the spec's lone-`start with` traversal example still parses. Merges F5 (D2 clause-order), F6 (D3).

**Change.** 1) §20: `read = "read", nl, [from-clause], { match-bind }, [ start-bind ], { follow-step }, [filter-clause], [view-clause], [asof-valid], [asof-recorded], [groupby-clause], [having-clause], [orderby-clause], [limit-clause], [offset-clause], [return-clause], end("read") ;` Remove the unified `binding = match-bind | start-bind` nonterminal. 2) Add a static well-formedness rule (not expressible in pure CFG): a `read` MUST contain at least one `match` or one `start with`; violation is a named `binding`-class error (`empty_read_binding`). 3) §8.3 line 400: delete "a step MAY carry `to <var>` repeatedly to form a path" (path-chaining is already `{ follow-step }`), and state that a `follow-step` whose source is not bound by a preceding start/follow is a `binding` error. 4) §17 line 787: the existing "clauses out of canonical order" `syntax` trigger now has a grammar to detect against.

**Rationale.** The grammar collapsed match/start into `binding, {binding}` in any order/count, accepting orderings and repetitions the §8.1 MUST forbids and rejecting none — so a parser built from the EBNF contradicts §8.1 and the §17 catalog (H1/H6/H9). The fix must not over-require `match` (the spec's own §8.3 example has only `start with`).

---

### R14 — Split comparators by arity so malformed comparisons fail at parse time  
**Severity:** major  |  **Location:** §20 comparison/comparator lines 1122-1127; §7.2; §24; §17 line 790  |  **Criteria:** H1, H9, H2

**Decision.** Replace the single arity-flexible `comparison` production (optional right operand for all comparators) with arity-specific productions, preserving parameterized list RHS. Merges F7 (D3).

**Change.** 1) §20: `comparison = operand, ws, binary-comparator, ws, operand | operand, ws, unary-comparator | operand, ws, "between", ws, operand, ws, "and", ws, operand | operand, ws, list-comparator, ws, list-operand ;` with `unary-comparator = "exists" | "is_none" | "is_not_none"`, `list-comparator = "in" | "not_in"` (is_one_of removed by R2), `binary-comparator` = the remaining 11, and `list-operand = list | parameter` (so `x in $list` still parses). 2) Add a `type`-class trigger in §17 for "comparator arity mismatch."

**Rationale.** The right operand was `[ ws , operand ]` — optional for every comparator — so `f.x equals` (missing RHS) and `f.x is_none 5` (unary with RHS) parsed, deferring arity to prose. Arity is decidable from the comparator token (a fixed prefix), so it must be grammar-enforced (H1/H9/H2).

---

### R16 — Make a bare symbol unambiguously a symbol literal, never a path root  
**Severity:** major  |  **Location:** §20 operand/path lines 1128-1130, 1138; §8.2 line 372; §5.4 line 173  |  **Criteria:** H1, L3, H4, L1

**Decision.** Require a path to carry at least one segment so a dotless token can only reduce to a symbol literal — removing the reduce/reduce conflict locally, without context-sensitive binding-table lookup. Resolves F1 (D3).

**Change.** 1) §20: `path = root , ( "." , symbol ) , { "." , symbol } ;` (one-or-more segments). 2) A variable used as a whole-record operand (only in return-item/aggregate-arg positions, never a comparison RHS) gets its own production `bound-var = var` permitted only where a record-valued operand is legal, OR is disallowed as a comparison operand. 3) Add a normative note + negative example: "A bare dotless lowercase word in operand position is always a symbol literal, never a variable reference."

**Rationale.** `operand = literal | path` with `literal⊇symbol` and `path` rooting at `var=symbol` made a bare token like `born_in` derive via BOTH alternatives (a reduce/reduce conflict), so two model families could emit divergent ASTs (string-literal vs single-segment path), breaking the §16 bijective-AST guarantee (H1/H4/L3). Requiring ≥1 path segment keeps the decision purely local with no context-sensitive lexing.

---

### R17 — Close boolean group blocks with a labeled end instead of bare braces  
**Severity:** major  |  **Location:** §20 group line 1116; §3 line 89; §7.3 lines 298-301; §21.1 line 1214  |  **Criteria:** L10, L3, H6, L1

**Decision.** Replace the `{ }` group delimiters with labeled `end` closers (`all … end all`, etc.), eliminating the `{ }` overload with map literals and the only unlabeled closer in CQL. Resolves F3 (D3). DEPENDS ON the R7 mandatory-end decision and interacts with R15.

**Change.** 1) §20: `group = ("all" | "any" | "none") , nl , condition , { condition } , end("all"|"any"|"none") | "not" , nl , condition , end("not") ;` (each closer echoes its opener). 2) Update §7.3 lines 298-301 prose and §8.4 line 411 example and §21.2 line 1244 from `any { … }` to `any … end any`. 3) Leave `{ }` solely as the map literal so no overload remains. 4) For one-line embedded contexts (R6), `all { a b }` becomes `all a b end all` on one line (whitespace inert).

**Rationale.** Group blocks were the only CQL block closing with bare `{ }`, and `{ }` also delimits map literals reachable as operands in the same `condition-list` — so the `}` closer was shared across two construct types and nesting required counting (L10), directly contradicting the spec's "blocks close with a labeled end" claim (H6). Labeled closers make truncation a hard local error.

---

### R18 — Make the return alias mandatory and unique  
**Severity:** major  |  **Location:** §8.6 line 446; §20 return-item line 1110; §8.6 examples  |  **Criteria:** L8, H6, H1, L1

**Decision.** Resolve the grammar-vs-prose conflict in favor of the (already mandatory) grammar: `as <alias>` REQUIRED for every return item, alias unique within a block. Resolves F11 (D1), F8 (D2 alias part).

**Change.** 1) §8.6 line 446: change to "`as <alias>` is REQUIRED for every return item; the alias is the column key. Aliases MUST be unique within a single `return` block." Delete the "OPTIONAL but RECOMMENDED ... defaulting to the last path segment" clause. 2) Add a named error for duplicate aliases within a block. 3) §20 line 1110 already mandates `as var` — no grammar change needed; prose now matches it, examples/AST already comply.

**Rationale.** §8.6 said the alias is OPTIONAL for plain paths (defaulting to the last segment) while the grammar made `as var` mandatory — a direct grammar/prose contradiction (H6/H1) so an implementer cannot build a conformant parser from the spec alone. The inferred-default-name also collided when two paths share a last segment (L8/L1).

---

### R21 — Make identifier categories context-free: forbid variable/alias/key names from the reserved vocabulary and reconcile the §5.1/Appendix-A inconsistency  
**Severity:** major  |  **Location:** §5.4 line 173; §22 Appendix A line 1375; §5.1 line 146; §20 fn-name/operand  |  **Criteria:** L3, H1, L9, H6

**Decision.** Replace the position-dependent reservation with a context-free rule: a variable/alias name MUST NOT be any reserved word (including function/direction/return-shape/view names), so every token's category is decidable in isolation. No new sigil needed. Merges F14 (D1 variable-collision), F11 (D3 fn-name).

**Change.** 1) §22 line 1375: replace "MUST NOT collide with a reserved word in a position where the parser expects that keyword" with "A variable name, return alias, or map key MUST NOT be any member of the closed reserved vocabulary (statement/clause keywords, connectives, comparators, return shapes, directions, barewords, OR function names). Violation is a `binding` error." 2) §5.1/§5.4: state the same full set so the two sections agree (currently §5.1 scopes the prohibition to "statement and clause keywords" only). 3) State the parse rule for functions: "A bare symbol immediately followed by `(` is a `function-call`; in every other operand position a bare symbol is a path root; post-dot `segment`s are always `symbol`, never function-calls" and pin the parsing class (LALR(1)) so the one-token `(` lookahead is sanctioned. Function names remain usable as post-dot field/map-key names (those positions are unambiguous), only barred as a bare root/var.

**Rationale.** Variables share the `symbol` shape and carried no sigil, so names like `effective`, `count`, `canon` were lexically indistinguishable from view/function/shape keywords, disambiguated only by parser position (context-sensitive lexing — L3/H1). §5.1 stated a flat prohibition while Appendix A stated a narrower positional one (H6 internal inconsistency). A context-free reserved-name rule fixes both without a CNL-interop-breaking sigil change.

---

### R22 — Encode closed enumerations as closed grammar alternations (view, transition target, validate strictness, severity)  
**Severity:** major  |  **Location:** §6.4 line 232; §11.1 line 581; §14 line 704; §14.2 line 724; §20 view-clause line 1098, transition line 1161, validate line 1181, rule-check line 1192  |  **Criteria:** H1, H6, L11, L3

**Decision.** Replace open `symbol` with closed alternations at each enumerated slot; for transition target, grammar accepts the six known states and the state-machine legality stays a semantic governance check. Also disambiguate the two "level" vocabularies. Merges F13 (D3), F8 (D5 conformance-level overload).

**Change.** 1) §20: `view-clause = "view", ws, view-name, nl ; view-name = "effective" | "canonical" | "proposed" | "waiting_room" | "submitted" | "pending" | "rejected" | "superseded" | "all" ;`. 2) `transition = ... , "to", ws, lifecycle-state, ... ; lifecycle-state = "submitted" | "waiting_room" | "proposed" | "canonical" | "rejected" | "superseded" ;` — keep all six so non-states (`frozen`) are grammar-rejected, but leave reachability/terminal-exit/`to superseded` as `governance` semantic errors (do not contradict §17 line 792). 3) `severity-val = "error" | "warning"` in rule-check. 4) Rename the validate strictness selector to avoid sharing the word "level" with processor conformance and align its value set to CNL's actual data-conformance levels: `at conformance <core | governed | strict>` (replace the spurious `query` value with `core`, making the "matching CNL §2.1" cross-reference true). 5) §14 prose: place both closed lists adjacently with a note distinguishing processor conformance `{query, governed, reasoning}` from data conformance `{core, governed, strict}`. 6) Add §17 diagnostics for an out-of-menu value at each slot. 7) Fix the §21.1 line 1233 view list to include `waiting_room`/`submitted` (currently omitted).

**Rationale.** Open `symbol` at closed-menu slots let `view banana`, `transition x to frozen`, `severity catastrophic`, `at level reasoning` be grammar-valid (H1/H6/L11). The `validate ... at level <query|governed|strict>` selector also overloaded the word "level" across two unequal vocabularies and falsely cited CNL (which uses `core`, not `query`) — a wrong-word trap (L3/L11/H6).

---

### R24 — Define self-supersession, re-supersession, supersession forks, and duplicate predecessors  
**Severity:** major  |  **Location:** §10 lines 556-560; §14.1 line 700; §17 line 792  |  **Criteria:** H2, H5

**Decision.** Add the missing degenerate-case rules as `governance` errors and extend the supersession validate check to detect forks. Resolves CQL-SELF-SUPERSEDE (D4). Use the existing class-based error model (no invented stable codes).

**Change.** In §10 add MUST rules, all `governance`-class: (1) a record MUST NOT supersede itself (any predecessor id = successor id); (2) the predecessor list MUST NOT contain duplicate ids; (3) a record already in state `superseded` MUST NOT be superseded again, and every record MUST have at most one `superseded_by` (no forks). Extend the §14.1 `supersession` validate row to detect forks (a record targeted by ≥2 distinct `supersedes`) and self-supersession, alongside the existing cycle/orphan/missing-target conditions. Add these triggers as examples under the existing §17 `governance` entry.

**Rationale.** The spec forbade only supersession cycles, leaving self-supersession, re-supersession of an already-superseded record, DAG forks (one predecessor, two successors), and duplicate predecessors undefined though grammatically well-formed — an H2 totality hole in the core mutation primitive (a fork makes the effective-view successor ambiguous).

---

### R25 — Define module execution: document order, all-or-nothing atomicity, read-your-writes, and total result ordering  
**Severity:** major  |  **Location:** §4.4 line 132; new §4.6 "Module execution model"; §15 line 738  |  **Criteria:** H2, H4, L12

**Decision.** Add a normative execution-model subsection (upgrading SHOULD→MUST) and replace implementation-defined row ordering with a mandatory total order. Merges F13 (D2 execution-order), CQL-13 (D6 result-order part).

**Change.** 1) New §4.6: "Statements execute strictly in document order (MUST). A module executes atomically — either every mutation commits or none does; on any statement error the whole module is rejected with no partial effect (MUST). A `read` observes the cumulative effect of all preceding statements in the same module (read-your-writes), with visibility resolved through that read's own `view`/`as_of`/`as_recorded` clauses. Two mutations are reorderable for canonicalization only if they touch disjoint record ids; otherwise document order is authoritative." Upgrade §4.4's transactionality SHOULD to this MUST. 2) §15 line 738: replace "a processor MAY return rows in any stable order" with "When `order by` is absent or non-total, rows MUST be ordered by the explicit keys (if any) then tie-broken by the lexicographic order of each row's canonical serialization (§16.2 C14N), uniformly across table, aggregate, and canon result shapes — results are therefore byte-deterministic." Do NOT make `order by` mandatory.

**Rationale.** §4.4 fixed document order but left read-your-writes visibility, atomicity, and transactionality implementation-defined ("SHOULD ... not mandated"), and §15 left unordered row order "any stable order" — so two conformant processors produce different results/byte-orders for the same module (H2/H4), and emission order silently changed meaning (L12).

---

### R26 — Close the error catalog with stable codes and mandatory resource/regex limits; bound the matches regex dialect  
**Severity:** major  |  **Location:** §17 lines 782-798; §18.3 line 814; §7.2 line 279; §24 line 1409; §2.1 line 67  |  **Criteria:** H5, H9, H3, H8

**Decision.** Promote the advisory error model to a closed MUST-enumerated catalog with stable codes, structured payloads, and precedence; mandate configurable limits with stated defaults; and pin a linear-time regex subset. Merges CQL-13 (D6 error/limits), CQL-14 (D6 regex), F10 (D4 unenforceable-MUST cleanup).

**Change.** 1) §17: declare the class set closed and MUST-enumerated; add stable string codes per class; mandate a structured payload `{ code, location, offending-token, expected-set, message }`; define reporting precedence (lex < syntax < reference < binding < type < capability < governance < duplicate < temporal < ambiguous_base < limit_exceeded < version). State every MUST/MUST NOT maps to exactly one code. 2) §18.3: change "SHOULD enforce" to "MUST enforce configurable limits with the following spec-stated defaults: [traversal depth N, total nodes M, result rows R, aggregation cardinality, regex time, wall-clock]; exceeding any is a `limit_exceeded` error." 3) §7.2 line 279 / §24 line 1409 / §18.3: "`matches` uses an RE2-style linear-time regex subset (no backreferences, no lookaround); a non-backtracking engine is REQUIRED and regex evaluation MUST be time/size-bounded" — making `matches` total and terminating by construction.

**Rationale.** The error model was advisory ("SHOULD report ... Recommended classes") with no stable codes or precedence, so malformed input MAY be silently accepted and no deterministic reference validator is buildable (H5/H9). `matches` admitted an unbounded backtracking regex on untrusted text (ReDoS) only SHOULD-mitigated (H3/H8). Limits were SHOULD with no defaults (H3).

---

### R27 — Remove omission-as-inferred-meaning: require governance-bearing fields, fix non-local base default, normalize pure defaults in the AST  
**Severity:** major  |  **Location:** §9 line 501-502; §6.4 line 234; §6.5 line 243; §8.6 line 467; §8.1; §4.5 line 136; §13 line 668  |  **Criteria:** L8, L9, H2

**Decision.** Split by class. Make the genuinely non-local `from`/`into` always required; require explicit governance-bearing fields (`status:`) OR materialize their resolved value so consumers never re-infer; normalize pure surface defaults (view, return, temporals) to explicit form in the AST; keep processor-filled stamps as materialized, author-forbidden. Merges F9 (D1 defaults), F13 (D5), CQL-DEFAULTS-OPTIONAL (D4), CQL-11 (D6).

**Change.** 1) `from`/`into` (true L9 non-local defect): require on every module-form read and mutation; delete the §4.5 single-base elision and the `ambiguous_base` error. Keep the embedded form (§4.1) as the one documented context with no base clause (host supplies it) and state that boundary explicitly. 2) `status:` on `assert`/`produce`: either require it explicitly, OR change the AST so an omitted status normalizes to a document-visible explicit value rather than deferring to the base's `meta.default_state`, so the record's authored-vs-inferred state is decidable from the document alone (L9). At governed/strict bases the processor still floors a non-pending status (preserve §13 line 672 curation gate; an author-supplied `canonical` at a strict base is rejected). 3) Pure surface defaults (view, return-shape, the two temporal clauses): state in §16 that an omitted `view` normalizes to explicit `view: effective`, omitted `return` to the canonical `as canon` shape, omitted temporals to resolved instants — so omitted and explicit surfaces are provably byte-identical ASTs (closes L1/L8 at the canonical layer without forcing surface verbosity). 4) Processor-filled `recorded_at`/`provenance.at`/computed `seal`: keep filling, mark "engine-authoritative, materialized into the stored record, MUST NOT be author-written." 5) `using rule`: keep as-is (defaults to none) or make it an explicit `using rule none` token — flagged as a minor OQ.

**Rationale.** The spec was saturated with omission-carrying-inferred-meaning (L8). The load-bearing defect is `from`/`into` and `status:`: identical query/assert text is valid-or-error depending on hidden load state (`from`) or means different final states depending on the base's `meta.default_state` (`status`) — both non-local (L9). Pure presentation defaults are safely resolved by AST normalization rather than forced surface verbosity.

---

### R8 — Forbid the optional semicolon and trailing comma  
**Severity:** minor  |  **Location:** §4.4 line 132; §5.5 line 177; §20 list/map productions (CNL §4.2/§20)  |  **Criteria:** L8, L1, H4, L14

**Decision.** Remove both inert optional tokens; each must be a hard reject, not normalize-away. Merges F10 (D1), F8 (D2 semicolon/comma part), F9 (D2 trailing comma), CQL-12 (D6 ;/comma part), CQL-TRAILING-COMMA-FALSEFRIEND (D4).

**Change.** 1) §4.4 line 132: delete "A `;` MAY terminate a statement and is otherwise ignored." and replace with "No statement separator is permitted; statements are delimited solely by `end <keyword>`." Add a `syntax`-class trigger for a stray `;`. 2) §5.5 line 177: change "A trailing comma is permitted in lists and maps." to "A comma separates elements and MUST NOT follow the final element; a trailing comma is a `syntax` error." 3) Because §5.5 says literals are "Identical to CNL §4.2," apply the identical trailing-comma change in CNL §4.2/§20 (or drop the "identical" claim) — flagged in R23.

**Rationale.** Both are optional tokens (L8) yielding two byte-spellings of one program (L1) with no canonical TEXT form (H4); the trailing comma is also a JSON/JS false-friend (L14, which names trailing-comma rules explicitly). The AST normalizes them away, but the model writes the surface.

---

### R15 — Forbid empty filter/having/group bodies and fix not-group arity  
**Severity:** minor  |  **Location:** §20 condition-list line 1114, group line 1116; §7.3 line 301; §7.5; §17 line 787  |  **Criteria:** H2, H1, L8, H6

**Decision.** Require at least one condition in each block, and exactly one child for `not`. Merges F8 (D3), CQL-EMPTY-BLOCKS (D4).

**Change.** 1) §20: `condition-list = condition , { condition } ;`; `group = ("all" | "any" | "none") , "{" , condition , { condition } , "}" | "not" , "{" , condition , "}" ;` (note: with R7 the brace groups remain brace-delimited — see OQ on group closers). 2) `derive`'s `from` uses `match-bind, { match-bind }, [start-bind]` (≥1 binding), matching `read`. 3) Add §17 `syntax` triggers: "empty filter/having/group body" and "wrong arity for `not` group (requires exactly one child)."

**Rationale.** Every repetition was zero-or-more, so `filter end filter`, `any { }`, `not { a b c }`, and zero-binding `derive from` parsed with no defined meaning — an H2 totality gap and a truncation-passes-validation hazard (`any{}` vacuously false silently drops all rows). `not`'s prose says "single child" but the grammar allowed many (H1/H6).

---

### R19 — Reject (don't silently ignore) a return shape combined with an item list  
**Severity:** minor  |  **Location:** §8.6 line 462; §20 return-clause line 1108; §17 line 787  |  **Criteria:** H2, H5, H6

**Decision.** Surface the already-existing grammar rejection and delete the silent-drop prose. Merges F14 (D2), F6 (D5), CQL-RETURN-SHAPE-DROP (D4).

**Change.** 1) §8.6 line 462: delete "Item list is ignored." Replace with "A return shape (`as canon`/`json`/`yaml`) takes no item list; supplying both does not parse — the grammar's `( return-shape | { return-item } )` alternation is exclusive — and is a `syntax` error." Apply to the `as json`/`as yaml` rows too. 2) §17 line 787: append to the `syntax` examples "return shape combined with a return-item list (mutually exclusive)." No grammar change (the alternation already rejects it).

**Rationale.** "Item list is ignored" described silent acceptance of contradictory input (the author wrote both a lossless shape and projection columns), which the grammar actually rejects — a prose/grammar contradiction (H6) and a silent-drop anti-pattern (H2/H5).

---

### R20 — Pin the version pragma to one spelling and define unknown-minor handling  
**Severity:** minor  |  **Location:** §4.2 line 118; §20 version line 1068; §17  |  **Criteria:** L8, H6, H1, H2

**Decision.** Fix the version grammar to allow multi-digit components with no sign/leading zeros, pin exactly one spelling per version, and define unknown-minor rejection with a dedicated error class. Merges F12 (D1), F14 (D3), CQL-UNKNOWN-MINOR (D4).

**Change.** 1) §20 line 1068: `version = digit , { digit } , "." , digit , { digit } , [ "." , digit , { digit } ] ;` with a note forbidding leading zeros (single canonical spelling). 2) §4.2: "The pragma MUST be exactly `%cql 1.0` for this version; a processor MUST reject any major version it does not support AND MUST reject (not partially execute) any minor version exceeding the highest it supports, emitting a `version` error citing requested-vs-supported. Unknown-minor constructs are never skipped or guessed." 3) Add a `version` error class to §17. 4) Apply the same version-production fix in CNL §20 (flagged in R23). Do NOT add a pragma `level` marker (the grammar is single and level-independent; statement-to-level mapping is already in §2.1).

**Rationale.** `version = digit "." digit ["." digit]` admitted both `1.0` and `1.0.0` (two spellings, L8/H6) and mis-lexed a future `1.10` as a syntax error rather than a clean version mismatch (H1). §4.2 specified reject-unknown-major but was silent on unknown-minor (H6 evolution-policy gap).

---

### R28 — Disambiguate the time-travel clauses, base-source `from` block, and now/today placement  
**Severity:** minor  |  **Location:** §6.5 lines 240-243; §8.1 lines 340-341; §20 asof clauses; §19.4/§19.5; §5.1 line 161  |  **Criteria:** L14, L3, L1, H7

**Decision.** Make the bi-temporal clauses structurally parallel and first-token-distinct, give the derive binding-block opener a distinct keyword from read's `from`, and remove now/today from the function catalog listing. Merges F5 (D5 as-of/as-recorded), F14 (D5 from overload), F6 (D2 now/today).

**Change.** 1) Rename the two travel clauses to symmetric first-token-distinct forms, e.g. `valid_at <instant>` (world-truth) and `recorded_at <instant>` (belief) — equal token count, distinguishing whole word at position 1, no shared `as` lead; update grammar (lines 1099-1100), §8.1, JSON keys (line 751), examples, the cheat-sheets, and add one negative example showing the wrong-axis query. 2) Rename `derive`'s binding-block opener from `from` to `source … end source` so `from @base:` always means name-a-base-single-line-no-closer; update §20 line 1171, §13 examples, reserved-word list, and define `end("source")`. 3) §7.4 line 311: move `now`/`today` out of the "Temporal:" function bullet and state once "`now`/`today` are bareword temporal values (§5.1), never functions, never written with `()`"; add a negative example that `now()` is rejected.

**Rationale.** `as of valid` / `as recorded` differ by one buried word at different positions and select opposite axes — a maximal swap hazard producing valid-but-wrong queries (L14/swap-hazard). `from` opened a no-closer one-liner in `read` but a labeled block in `derive` — one keyword, two grammars (L3/L1). Listing `now`/`today` beside `year(t)` in a "Functions" section invites the ungrammatical `now()` (H7).

---

## Open questions (need a product decision)

1. R3/R23 numeric model: confirm the canonical resolution of `integer` vs `decimal`. The verdicts establish CNL line 170 and the C14N `.0`-stripping rule lean toward ONE unified `number` type (so `confidence: 1` == `1.0` and is valid). Adopting unification (R23) means dropping the separate integer/decimal type names or recasting them as schema constraints on `number`. Confirm this is the intended product semantics rather than strict integer/decimal separation (which would contradict CNL and break decimal-aggregate comparisons).

2. R9/R23/R8/R20/R7 CNL ripple: several fixes break the spec's 'identical to CNL' contracts unless mirrored in CNL — bare-path removal (R9, CNL §15.6 uses `count(self.content.tasks)`), trailing-comma ban (R8), mandatory end-label (R7, originates in CNL), version grammar (R20), and the self-typing-literal/normalization decisions (R23). Confirm authority to amend CNL/1.0 in lockstep, or whether CQL should instead drop the 'identical to CNL' claims and diverge (the former is strongly preferred for regularity).

3. R3 withdrawal model: confirm replacing the `reject`/`retract` keywords with a single `withdraw … cause: not_accepted|erroneous` statement is acceptable, versus the lighter-touch alternative of keeping ONE keyword and removing the sugar tag. The single-statement-with-required-cause makes the distinction machine-visible (preferred), but renames public keywords.

4. R17 group closers: R6 unifies on the block boolean form and R7 mandates labeled `end` closers. Confirm whether boolean groups should adopt labeled `end all`/`end any` closers (R17, full L10 consistency, recommended) or retain `{ }` braces (simpler but leaves the only unlabeled closer and the map-literal `{ }` overload). These are coupled decisions.

5. R27 status defaulting: confirm whether an explicit `status:` line should be REQUIRED on every `assert`/`produce` (maximally explicit) versus materializing the resolved default into a document-visible AST value (less verbose surface). Both satisfy L9; the choice is a verbosity-vs-mandate product call. Likewise confirm whether `using rule` should become an explicit `using rule none` token (R27 item 5).
