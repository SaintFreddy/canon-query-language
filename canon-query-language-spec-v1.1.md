# Canon Query Language — Formal Specification

**Spec ID:** CQL/1.1
**Status:** Final for implementation
**File extension:** `.cql`
**Media types:**
- `application/vnd.canon-query+text` — the authored `.cql` text surface (the **only** surface a producer authors; its single canonical rendering is the Canonical CQL Text Form, §16.4);
- `application/vnd.canon-query+json` — the canonical query AST (JSON-C14N, §16.2): the **sole** equality / deduplication / content-addressing substrate for a query.

**Companion spec:** Canon Notation Language (`CNL/1.1`) — a separate document. CQL operates on data expressed in CNL and **is** the only query, traversal, governance-mutation, and reasoning language for Canon. CNL itself has no expression evaluator (CNL §1.2); a CNL processor treats every embedded CQL payload — a Composition `rule` `check:` value and a record `core.provenance.derivation.query:` value — as **opaque inert data** (CNL §11.5, §15.6), never parsed or evaluated by CNL at any conformance level.

**Common Lexical Core:** CQL/1.1 and CNL/1.1 share **one** lexical foundation, the **Common Lexical Core (CLC)**, defined normatively **once** in CNL/1.1 (§4.2–§4.5, §13.4) and consumed here **by reference** under the content-digest pin of §3.1. CQL does not redefine any CLC construct.

This specification is normative. The key words **MUST**, **MUST NOT**, **REQUIRED**, **SHALL**, **SHALL NOT**, **SHOULD**, **SHOULD NOT**, **MAY**, and **OPTIONAL** are to be interpreted as described in RFC 2119 and RFC 8174 when, and only when, they appear in all capitals (§2). Every **MUST** / **MUST NOT** in this document **that a CQL input can violate** has a corresponding detection-and-rejection path in the closed error catalog of §17; the remaining MUSTs are positive processor/host obligations (atomicity, total-order determinism, no-authorization, no ambient I/O, canonical printing, the `read_only` floor) whose conformance is verified by the §19 corpus and the round-trip / atomicity properties, not by a rejection code. Every **SHOULD** states its non-compliance consequence there.

---

## 0. Abstract

The Canon Query Language (CQL) is the dedicated query, traversal, mutation, and reasoning language for Canon data. Where the Canon Notation Language (CNL) defines the `.canon` file format, its data model, and its grammar, CQL defines how to **read** a Canonbase, **traverse** the entity/relation graph inside it, **derive** new knowledge by stated inference, and **evolve** it through governance — always respecting Canon's two non-negotiable invariants: **immutability of substance** (a claim's `core` never changes) and **governed evolution** (knowledge changes only by supersession and lifecycle transition, never by silent edit).

CQL is **LLM-native first**, sharing CNL's design philosophy exactly: explicit over implicit, exactly one canonical way to express each thing, named operands everywhere, named comparators with no operator overloading, a small closed vocabulary, blocks closed by a labeled `end`, prefix-tagged references, and parser-inert whitespace. A model translates a natural-language question into valid CQL, and reads CQL back into intent, without relying on implicit rules. CQL deliberately trades token density for in-context legibility; this is the correct trade for first-encounter generation reliability, and any token density a deployment needs is produced by an external, non-authored codec over the canonical AST (§16) — **never** by a second surface syntax a model authors or reads.

CQL is **not** SQL and **not** a general graph language; its mutation surface is deliberately *governance-shaped*. There is no `UPDATE … SET` and no `DELETE`. Every change to a Canonbase is expressed as one of a small closed set of governance-aware statements that preserve the append-only ledger.

This document **stands alone** given the named, digest-pinned **Common Lexical Core** (CNL/1.1, pinned at §3.1) supplied in context: CQL consumes the CLC's scalar-constructor literals, strings, references, collections, numeric and temporal models, and canonical-JSON / C14N rules **by reference** and defines none of them, so there is exactly one definition of each shared construct and nothing to reconcile on conflict (§3). Everything CQL *adds* — the statement layer, the `$` parameter sigil, the path and expression language, and the query data-model views — is specified here in full, with no load-bearing forward-promise (§3.1).

> Note on the name: "CQL" also names Cassandra Query Language and the Contextual Query Language. This specification's CQL is unrelated to either; the acronym is reused deliberately within the Canon ecosystem.

---

## 1. Design goals and non-goals

### 1.1 Goals (in priority order)

1. **LLM legibility and generation reliability — even with no prior training on Canon.** A model encountering CQL for the first time, in context, emits syntactically valid CQL from a natural-language question and parses CQL into structured meaning without memorizing implicit conventions. The failure modes of ad-hoc query languages — positional arguments, overloaded glyphs (`=` versus `==`, `<` as both comparison and delimiter), implicit joins, ambiguous precedence — are removed **by construction**: named comparators only (§7.2), no symbolic operator anywhere (§5.2), one fixed clause order per statement (§8.1), every block closed by a labeled `end` echoing its opener (§5.5). This reliability is bought at a deliberate token cost.
2. **Faithfulness to the Canon data model.** A query sees exactly the model CNL defines: immutable `core`, mutable `status`, the dual `assertion` + `content` representation, the bi-temporal axes, provenance, and the governance lifecycle (§6). Nothing in CQL can produce or observe a state CNL cannot represent.
3. **Governed, immutable mutation.** Every write is expressed through supersession and lifecycle transition (§9–§14). There is no operation that edits a claim's substance or hard-deletes a record. The ledger is append-only; "current truth" is a *derived view* (§6.4), never a stored one.
4. **Lossless round-trip — twice over.** (a) Every CQL statement maps bijectively, up to canonicalization, to a JSON **AST** (§16), so queries themselves are portable and tool-independent. (b) Query *results* are emittable as `.canon`, canonical JSON, or canonical YAML with no semantic loss (§8.6, §15, §16.3), so a query is a lossless extraction tool.
5. **Bi-temporal and governance-aware retrieval.** First-class time travel along both valid time and transaction time (§6.5), and first-class selection by governance view (§6.4), each evaluated against a single pinned evaluation instant `E` (§6.6).
6. **Safety by construction.** Parameterized queries prevent injection (§18.1); Composition `check` expressions evaluate in a sandboxed, read-only, side-effect-free, resource-limited evaluator (§18.2); graph functions are bounded and terminating (§7.6, §17.3).
7. **Determinism.** For a fixed canonical query text, base snapshot, parameter map, evaluation instant `E`, and configured-limit set, the result bytes, seals, and diagnostics are uniquely determined (§4.7, §15, §17.4) — a query has one meaning and one canonical encoding (§16).

### 1.2 Non-goals

- CQL is **not** a schema language. Kinds, relations, and constraints are declared in CNL **Composition** blocks (CNL §15). CQL only *evaluates* the boolean `check` expressions those constraints embed (§7, §14.2; CNL §15.6).
- CQL is **not** a general-purpose programming language. It has no user-defined functions, no loops, no recursion, no assignment, and no control flow (§7.4). Reasoning is expressed declaratively via `derive` (§13), which is single-pass, non-recursive, and terminating.
- CQL does **not** define a storage engine, an index format, a transport, or an authorization model. It defines statement semantics over the abstract CNL data model (§6).
- CQL does **not** optimize for token efficiency, and **not** for human readability, git/diff-friendliness, or typing ergonomics. The single optimization target is in-context generation and validation reliability for a model never trained on Canon; every verbose choice in this document is justified solely on that ground (§1.3).
- CQL ships **exactly one** authored surface syntax (§1.3). There is **no** compact, abbreviated, or "v2" dialect a model authors or reads.

### 1.3 Optimization target

This document specifies the **single** surface syntax of CQL/1.1: a verbose, self-describing query language whose sole target is **in-context learnability** — a model never trained on Canon writes valid CQL from a natural-language question when shown the language in its context, and self-checks a generated query by round-tripping it through the canonical AST (§16.4). Every verbose choice — spelled-out clause keywords, named comparators rather than symbols, blocks closed by a labeled `end`, named return aliases — buys zero ambiguity and that first-encounter reliability rather than minimizing tokens.

There is **exactly one** CQL surface. Any token-density a deployment requires (for example, queries generated at high volume by agents, or the `core.provenance.derivation.query` text retained verbatim in every `derive`-produced record, CNL §11) is produced by an **external, non-authored codec** over the canonical AST (§16) — a mechanical transform, never a second dialect a model emits or interprets. This is a direct consequence of the one-canonical-way principle: a parallel compact encoding would be a second decision fork a model could pick or blend and mis-complete, cancelling the verbosity-for-soundness thesis on which this language rests. Density, if ever needed, comes from that external codec, never from an authored second surface.

---

## 2. Conformance and terminology

The key words **MUST**, **MUST NOT**, **REQUIRED**, **SHALL**, **SHALL NOT**, **SHOULD**, **SHOULD NOT**, **MAY**, and **OPTIONAL** are to be interpreted as in RFC 2119 / RFC 8174, when and only when they appear in all capitals (§0). Every **MUST** / **MUST NOT** in this specification **that a CQL input can violate** maps to **exactly one** error code in the closed catalog of §17; the remaining MUSTs are positive processor/host obligations (atomicity, total-order determinism, no-authorization, no ambient I/O, canonical printing, the `read_only` floor) whose conformance is verified by the §19 corpus and the round-trip / atomicity properties, not by a rejection code (§17 codes are exclusively input-malformation rejections). Every **SHOULD** states its non-compliance consequence there. A conformant processor emits only codes from that catalog (§17.1).

### 2.1 Processor conformance levels

A CQL **processor** declares exactly one of **three** conformance levels. The levels are **nested and totally ordered**: each level includes every capability of the level below it. The level set is **closed** — there is no fourth level and no partial level.

| Level | Includes | Capability added at this level |
|---|---|---|
| `read_only` | — | Evaluates `read` (binding, traversal, filtering, governance views, bi-temporal travel, aggregation, ordering, paging, return shaping) and the full path and expression language (paths, the named comparator catalog, the boolean groups, the closed function catalog) — §6, §7, §8; **and `validate`** (§14, the built-in `check` catalog plus custom `check rule`s), the one **governed** statement that mutates nothing and so runs at this floor. **Read-only:** no statement at this level mutates a base. This is the level a CNL Composition-constraint `check:` evaluator (§18.2) and a `validate` `check rule` evaluator require, and the floor every processor MUST implement. |
| `mutating` | `read_only` | The governance-aware mutations `assert`, `supersede`, `transition`, `reject`, `retract` (§9–§12) — each governed, immutable, and append-only. |
| `reasoning` | `mutating` | `derive` (§13, single-pass, non-recursive, terminating) — the reasoning/production statement. (`validate` is **not** added here: it is read-only and available at every level, from the `read_only` floor up, §14.) |

A processor **MUST** reject any statement above its declared level with a `capability.unsupported_statement` diagnostic (§17.2), citing the statement keyword and the level it requires; it **MUST NOT** silently ignore, downgrade, or partially execute it. The level a statement requires is fixed by the statement keyword alone (the table above), so the requirement is decidable from a single token: `read` and `validate` require `read_only`; `assert` / `supersede` / `transition` / `reject` / `retract` require `mutating`; `derive` requires `reasoning`. (`validate` is the one **governed** statement that requires only the `read_only` floor — it observes and reports, it never mutates, §14.)

These three are the **processor** conformance levels — what a query engine *implements*. They are **distinct** from the three CNL **data** conformance levels `{ core, governed, strict }` (CNL §2.1), which describe how strictly a *base* is validated and which CQL reuses **only** as the `validate` strictness selector `at conformance <core | governed | strict>` (§14). The two closed sets are never conflated: a processor has a `read_only | mutating | reasoning` capability level; a `validate` invocation names a `core | governed | strict` data-conformance target.

### 2.2 Glossary

The following terms are used throughout with these fixed meanings. Where a term is a CLC construct (consumed from CNL, §3.0), the CNL definition governs and the gloss here is a pointer.

- **Statement.** One complete CQL operation — `read`, `assert`, `supersede`, `transition`, `reject`, `retract`, `derive`, or `validate` — opened by its keyword and self-delimited by a labeled `end <keyword>` (§5.5).
- **Module.** A `.cql` source: a version pragma, an optional evaluation-instant pragma, and a sequence of one or more statements (§4.1, §4.7). The other context a CQL fragment appears in is the **embedded form** (§4.1).
- **Active base / write base.** The Canonbase a statement runs against. A `read` names its source(s) with `from @base:<id>`; a mutation names its single target with `into @base:<id>`. In module form both are **always required** (§4.5); the embedded form is the one context in which the host supplies the base.
- **Evaluation instant `E`.** The single pinned UTC `ts` against which a module or statement is evaluated — declared as a required input, never read from an ambient clock (§4.6, §6.6). `now`, `today`, `age`, the present-instant travel defaults, and every otherwise-defaulting timestamp resolve against `E`.
- **Binding / variable.** A bare lower-snake name introduced by `as <var>` in a binding or traversal clause and used as a path root during evaluation (§5.4, §7.1). A variable carries **no** sigil, distinguishing it on sight from a reference (`@…`) and a parameter (`$…`).
- **Parameter.** A `$`-sigil placeholder bound out-of-band through a parameter map, never substituted as source text (§5.3, §18.1).
- **Reference.** A `@`-sigil CLC identifier in one of the three CNL §6.1 shapes — `@ns:id`, `@base::ns:id`, and the versioned `@composition:id/M.N` — typed by its namespace (§3.0; CNL §6). The `@composition:id/M.N` form appears only as an opaque reference value, never as a `from`/`into` base operand or a navigable record id.
- **Path.** A fully-qualified dotted navigation expression rooted at a variable, parameter, or reference (§6.2, §7.1). There is **no** bare-name shortcut.
- **View.** A governance-defined subset of a base selected before filtering (§6.4); the default is `effective`.
- **Effective view.** Records whose `status.state` is `canonical` and which are not transitively superseded by a `canonical` record (CNL §12.6) — the derived "current truth."
- **Comparison / condition / group.** The atoms and labeled-end boolean groups of the expression language (§7).
- **AST.** The canonical JSON form of a statement or module (§16), the sole equality/seal/dedup substrate for a query.
- **Common Lexical Core (CLC).** The shared lexical and canonicalization foundation defined once in CNL and consumed here by reference under the §3.1 digest pin (§3).

## 3. Relationship to CNL and the Common Lexical Core (CLC)

CQL is a companion of the Canon Notation Language (`CNL/1.1`). The two specifications share **one lexical foundation**, the **Common Lexical Core (CLC)**, defined normatively **once** in CNL and **consumed by reference** here. CQL does **not** redefine, restate, or re-specify any part of the CLC; there is exactly one definition of each CLC construct, so there is no second form and nothing to reconcile on conflict.

CQL **is** the only query, traversal, governance-mutation, and reasoning language for Canon; CNL itself has no expression evaluator and treats every embedded CQL payload (a Composition `rule` `check:` value and a record `derivation.query:` value) as **opaque inert data** (CNL §1.2, §11.5, §15.6). This section binds CQL to the CLC, pins the exact CLC bytes by digest (§3.1), and states precisely what CQL **consumes** versus what CQL **adds** (§3.2).

### 3.0 What CQL consumes from CNL (the Common Lexical Core)

The **Common Lexical Core** is the set of lexical and canonicalization constructs that both languages share. It is defined normatively in **CNL/1.1 §4.2–§4.5 and §13.4** (and the grammar productions of CNL §20.2, §20.6–§20.8), and is **the same** bytes CNL itself parses. CQL consumes the following from the CLC **by reference**; CQL defines **none** of them and contains no second copy:

- **Scalar literals via self-typing constructors.** Every non-string scalar is written with a mandatory, prefix-visible constructor that fixes its type at the literal site (CNL §4.2, §4.2.1): `int(<int-literal>)`, `dec(<dec-literal>)`, `bool(true)` / `bool(false)`, `date(<full-date>)`, `ts(<date-time>)`, `dur(<iso-duration>)`, `sym(<symbol-token>)`. A constructor and its argument form **one contiguous lexical token** with no interior whitespace (`int(42)`, never `int( 42 )`). The argument is a **single bare canonical literal token** of the constructor's own type: no expression (`int(2024+1)` rejected), no coercion (`int("5")` rejected), no nesting (`int(int(5))` rejected), no radix/separator/exponent/sign-zero noise, and exactly **one** canonical spelling per value (CNL §4.2.1, codes `CNL-LITERAL-EMPTY-ARG` < `CNL-LITERAL-NONLITERAL-ARG` < `CNL-LITERAL-TYPE-MISMATCH` < `CNL-LITERAL-NONCANONICAL`).
- **Strings.** A string value is **always** double-quoted (`"…"`), using the closed, finite escape alphabet of CNL §4.2.4. There is **no** `string(…)` constructor; `string` is not a value-position word (CNL §4.2.1).
- **The sole bareword scalar `none`.** `none` is the null literal — the only value written without quotes, a constructor, or a sigil (CNL §4.2). (CQL adds two further reserved barewords, `now` and `today`, that are **not** literals; see §3.2 and §5.6.)
- **References.** One sigil `@`, the **three** CLC reference shapes of CNL §6.1: `@ns:id` (intra-base, the canonical spelling); `@base::ns:id` (cross-base); and the versioned `@composition:id/M.N` (composition-ref, the `/M.N` a distinct version segment, not part of the local-id). The `urn:canon:…` projection is a transport/identity form only and never appears in a CQL body (CNL §6.1, §6.3). CQL consumes all three shapes, but the `@composition:id/M.N` form appears **only** as an opaque reference VALUE (subject to `equals` / `references` under CNL §13.4 rule 7), **never** as a `from`/`into` base operand or a navigable record id. A reference is typed by its namespace (CNL §6.2): the Canon-kind namespaces `entity`, `relation`, `fact`, `preference`, `episode`, `procedure`, `note` (and bound-Composition kinds); the system namespaces `base`, `composition`; and the origin namespaces `trace`, `source`, `agent`, `tool`, `external`. `local-id` and the reference forms are the CLC's, not CQL's.
- **Collections.** The list value `[ … ]` and the inline map value `{ … }` (CNL §4.3, §4.3.1), including the **no-trailing-comma** rule (`CNL-SYNTAX-TRAILING-COMMA`) and the inline-map uniqueness (M2) and canonical-key-order (M3) rules.
- **The numeric model.** Two distinct numeric types, `int` (the mathematical integers, unbounded magnitude) and `dec` (arbitrary-precision base-10 decimals, exact), with **no IEEE-754 floating point at any stage** (CNL §4.2.3). `int` and `dec` are **distinct types**: `int(1)` is **not** data-equal to `dec(1.0)`. The cross-type numeric **comparison preorder** is the CLC's (CNL §4.2.3); CQL invokes it but does not redefine it, and consumes it **only** in the ordered comparators (`greater_than`/`at_least`/`less_than`/`at_most`, §7.2) and in the `min`/`max`/`sum`/`avg` common-type rule (§7.4.2) — **not** as a sort tie-break. CQL `collect` and every untotaled sort order elements by ascending code-point over each element's **canonical-JSON serialization** (§16.2 case 1, §15.2 rule 2), under which the tag lead `dec:` sorts **before** `int:`; CQL does **not** use the CNL `int`-before-`dec` numeric tie-break to order any result, and no CQL construct value-sorts a mixed `int`/`dec` multiset retaining both elements. CQL performs **no** type conversion of its own — there is no `convert` operation in CQL; comparisons are type-aware (a value never changes type).
- **The temporal model.** The single RFC 3339 / ISO-8601-subset canonical forms for `date`, `ts`, and `dur` (CNL §4.2.1, §13.4 rule 8), including UTC-`Z`-only timestamps and the no-cross-designator-carry duration rule.
- **Canonical JSON / C14N (the seal/equality substrate).** The canonical JSON form (JSON-C14N) of CNL §13.4 — UTF-8 without BOM, LF line separators, NFC normalization (rule 0), strictly ascending NFC code-point object-key order (rule 2), array order (rule 3), the tagged-string number projection (rule 4, `"int:N"` / `"dec:D"`), the reserved tag-escape for strings (rule 5), the three distinct shapes for ABSENT / `none` / empty-collection (rule 6), reference projection (rule 7), the single temporal form (rule 8), and inline-map projection (rule 9). This is the sole substrate for sealing, equality, deduplication, and content-addressing in **both** languages (CNL §13.4).
- **The frozen Unicode version and NFC normalization authority** (CNL §3.1, §13.4 rule 0): the single normalization authority that every code-point ordering and every equality test in either language consumes.

Because each of these is defined once, in CNL, and consumed here unchanged, the CLC has **exactly one** definition. CQL therefore introduces no divergent lexis and no "CNL governs on conflict" clause — there is no conflict to govern.

### 3.1 The CLC digest pin

CQL/1.1 reads the CLC from a **specific** revision of the CNL/1.1 specification, identified by a content digest. The pin is a **build-time integrity binding**: it fixes *which* CNL bytes the CLC is read from, so that a downstream tool can prove it consumed the intended lexical core.

The pinned CLC digest is:

```
sha256:nfc-lf:2418e23d61ac0e81e85805d4a9f2eaacde1349f5a5658d883039def50d33a76f
```

This is the SHA-256 digest over the UTF-8 bytes of the pinned CNL/1.1 specification after NFC and LF normalization, the specification hashed as an **opaque byte stream** — the **same digest discipline and the same canonical string form** CNL uses for its `meta.cql_pin` field (CNL §7.2.1, §11.5), in the symmetric direction. The canonical string form is `sha256:nfc-lf:<hex>`: it prefixes both the algorithm name (`sha256`) **and** the normalization tag (`nfc-lf`, recording the NFC+LF normalization applied before hashing), exactly as shown — byte-for-byte the surface CNL's `cql_pin` form-check (`CNL-SCHEMA-CQL-PIN-FORM`, CNL §7.2.1) requires, so a value emitted in either direction is accepted by the other's form-check. The two pins differ only in **which** spec's bytes they hash (CQL pins CNL's bytes; CNL's `cql_pin` pins CQL's bytes), never in the string form.

**CQL's normative meaning is complete and independent of the digest value.** The digest pins integrity, not semantics:

- CQL's grammar, semantics, error model (§17), conformance levels (§2.1), and every static rule are **fully self-contained** through the CLC, which is itself **fully specified text** in CNL/1.1 — not a deferred or to-be-determined artifact. Nothing in CQL's normative content depends on the digest *value*: the digest is computed *over* already-specified CNL bytes; it does not *supply* any meaning.
- An **unfilled** digest denotes an **unbuilt** artifact — a specification not yet pinned to a published CNL revision — **never** optional, deferred, or under-specified semantics. There is no forward-promise here: the CLC content exists and is normative whether or not the digest field has been filled at build time.

A processor that loads both specifications **MUST** verify that the CNL it consumes the CLC from hashes to this digest; a mismatch is a `version` error (§17), the same class that carries a CLC-version mismatch and an unsupported version pragma (§4.2). Verifying the pin is a build-time check, not a parse-time semantics gate.

### 3.2 What CQL adds to the CLC

On top of the consumed CLC, CQL/1.1 defines — and is the sole home of — the following, which CNL does **not** define:

- **A statement layer** (`read`, `assert`, `supersede`, `transition`, `reject`, `retract`, `derive`, `validate`) with its own closed keyword set (§5.1), each statement self-delimited by a labeled `end <keyword>` (§5.5).
- **One new sigil, `$`, for parameters** (§5.3). A `$name` parameter is a placeholder bound out-of-band through a parameter map; it is **never** substituted as source text (§18.1). The three sigils are therefore distinct on sight: `@` introduces a **reference**, `$` introduces a **parameter**, and a bare lower-snake name (where the grammar admits one) is a **variable** (§5.4) — and a CLC symbol value is always written `sym(…)`, never bare, so no bare lower-snake word is ever a literal.
- **Two reserved evaluation barewords, `now` and `today`** (§5.6), beyond the CLC's sole bareword `none`. These are **not** literals and have no spellable constructor form: they name the pinned evaluation instant `E` (§4.6), so there is no type-from-spelling risk — they are reserved words, not inferred-type values. They are **never** written with `()`. The complete closed bareword set in CQL is therefore exactly **`{ none, now, today }`** (`none` consumed from the CLC; `now` and `today` added here).
- **The path and expression language** (§7) — paths, the named comparator catalog, the labeled-end boolean group surface, and the closed function catalog — which CNL references but does not define (CNL §15.6 routes its `check:` field to a CQL `condition-seq`, §7.3).
- **The query data model views** (§6) — the logical record view over fully-qualified paths, the governance views, the bi-temporal travel axes, and the evaluation instant `E` — i.e. the model the CLC object model *presents to a query*.

Everything CQL adds is layered on the CLC and inherits its canonicalization: a CQL statement's canonical AST and canonical text (§16) are serialized under the **same** CNL §13.4 C14N rules consumed from the CLC, so CQL and CNL never disagree about number form, temporal form, string escaping, key order, or NFC normalization.

## 4. Query module format basics

This section fixes the two contexts CQL appears in (§4.1), the encoding and the two module pragmas — the version pragma (§4.2) and the evaluation-instant pragma (§4.6) — comments (§4.3), the statement sequence and the absence of any separator (§4.4), the **always-required** active base (§4.5), and the module execution model with its total result-order determinism (§4.7). Every literal in every example is a self-typing CLC constructor, every path is fully-qualified, every block is closed by its labeled `end`, and only named comparators appear (§3.0, §5, §6.2, §7).

### 4.1 Two forms: module and embedded

CQL appears in exactly two contexts:

1. **Module form** — a `.cql` file or API payload carrying one or more statements (§4.4). A module **MUST** begin with the version pragma (§4.2), followed by the evaluation-instant pragma when and only when the module is time-bearing (§4.6). In module form a `read` **MUST** name its source base with `from` and every mutation **MUST** name its target base with `into` (§4.5).
2. **Embedded form** — a single `condition-seq` (§7.3) embedded in a CNL Composition `rule` `check:` field (CNL §15.6), or a single `read` sent over an API. The embedded form carries **no** pragma and **no** base clause: the host supplies the language version, the evaluation instant `E` (§4.6), and the base out-of-band. The embedded form is the **one** context in which a base clause is absent; it is never absent in module form (§4.5).

The two forms differ only in their framing (pragmas and base clauses), never in the expression or statement grammar: the same `read` body, the same `condition-seq`, and the same canonical AST (§16) underlie both. There is no third form and no compact dialect (§1.3).

### 4.2 Encoding and the version pragma

- A `.cql` module **MUST** be UTF-8 without BOM; input line endings LF or CRLF, normalized to LF for the canonical form (§16.4). Text is NFC-normalized per the CLC (§3.0; CNL §13.4 rule 0).
- The **first** non-blank, non-comment line of a `.cql` module **MUST** be the version pragma:

```
%cql 1.1
```

The pragma identifies the language and the two-component `major.minor` version (exactly two decimal digit groups separated by a single `.`, no third component) in its **single canonical spelling**: decimal digit groups separated by `.`, with **no** leading zeros in any group and no surrounding decoration. A pragma not in this exact spelling is a `version.malformed_pragma` error (§17.2).

A processor **MUST** reject — never partially execute — any `%cql` **major** version it does not support (`version.unsupported_major`), and **MUST** reject any `%cql` **minor** version exceeding the highest minor it supports (`version.unsupported_minor`), in each case emitting a `version` diagnostic citing the requested-versus-supported version. An unknown-minor construct is **never** skipped, guessed, or partially executed. The embedded form (§4.1) carries no pragma; the host supplies the version, and a host that supplies an unsupported version raises the same `version` class at runtime.

The `version` error class also carries the **CLC digest mismatch** trigger (§3.1, `version.clc_digest_mismatch`): before processing any CQL, a processor that loads both specifications **MUST** verify that the CNL it reads the CLC from hashes to the §3.1 pinned digest, and **MUST** reject a mismatch with a `version` diagnostic citing the requested-versus-supplied digest. This verification operates only on the in-context artifact set and **MUST NOT** trigger network, file, or ambient I/O during parse or validation (§18.5).

### 4.3 Comments

A `#` begins a comment that runs to end of line; this is the one comment form, consumed from the CLC (§3.0; CNL §3.4). A comment is a parser-inert separator: removing every comment yields a byte-identical AST (§5).

```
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

### 4.4 Statements and separation

A module is the version pragma, the optional evaluation-instant pragma (§4.6), and a sequence of **one or more** statements (§4.7). Each statement is **self-delimited** by its labeled closing `end <keyword>` (§5.5) — `end read`, `end assert`, and so on. **No** separator appears between statements: a stray statement separator such as `;` is a `syntax.statement_separator` error (§17.2), and a trailing comma anywhere is a `syntax.trailing_comma` error. Statements are delimited **solely** by their labeled `end <keyword>`; there is no optional terminator. Statements in a module execute in document order under the execution model of §4.7.

### 4.5 The active base — always required in module form

In **module form** the base is **always written**, never inferred:

- A `read` **MUST** name its source(s) with `from @base:<id>` (§8.1); the clause **MAY** list several bases for a federated read (§8.2). Omitting `from` in module form is a `syntax` error (the grammar requires the clause, §20.4) — there is **no** single-base elision and **no** `ambiguous_base` error (both removed).
- Every mutation (`assert`, `supersede`, `transition`, `reject`, `retract`, `derive`) **MUST** name its single target with `into @base:<id>` (§9–§13). The `into` clause is required on the surface **and** is a required field of every mutation's AST node (§16.1).

The embedded form (§4.1) is the **one** context with no base clause: the host supplies the base. This is the sole place a base is unwritten, and it is a host obligation, not a CQL elision.

#### 4.5.1 One write base per module

CQL/1.1 defines **no** cross-base, distributed, or two-phase write. Within a single module, **all** `into` targets **MUST** denote the **same** base — byte-identical canonical `@base:<id>` references. Two distinct write targets in one module is a `binding.multi_base_write` error (§17.2), raised **before** any execution, citing the two-or-more differing base references. A module containing no mutation has no write base (vacuously satisfied).

A record-targeting mutation whose target record is **not** resident in its `into` base is a `reference.target_base_mismatch` error (§17.2), also raised before execution. Federated **reads** (`from @base:A, @base:B`, §8.2) are unaffected by this rule: reads are side-effect-free and may range over many bases.

### 4.6 The evaluation instant `E`

Every module or statement execution resolves against **exactly one** evaluation instant `E`: a single UTC `ts`, declared as a **required input** and **never** read from an ambient clock (CNL parsing performs no clock I/O, CNL §6.5; CQL inherits this discipline). `E` is **identical** for every statement and every view computation in a module (§6.6). `E` is **never** a `$param` and **never** the barewords `now` / `today` (those *reference* `E`; they do not *declare* it).

**What `E` fixes.** `now` resolves to `E`; `today` resolves to the UTC date of `E` (§5.6). `age(t)` is measured from `t` to `E` (§7.4.3). A `read` with **neither** `valid_at` nor `recorded_at` evaluates at valid-time `E` and transaction-time `E` (§6.5).

**The closed `E`-defaulting rule.** CNL defines **no** core field that defaults to "the current instant": `core.temporal.observed_at`, `valid_from`, `valid_to`, and `recorded_at` are all author-supplied-or-**ABSENT**, with **no** value substituted on omission (CNL §8.5, §10) — an omitted `observed_at` stays ABSENT ("not stated"), it is **never** fabricated to `E`. The **only** `E`-defaulting constructs in CQL are therefore (1) the explicit evaluation barewords `now` / `today` and the `age(t)` function, which resolve against `E` (§5.6, §7.4.3); (2) a **`derive`'s engine-materialized `core.provenance.at`**, which is set to `E` (§13.4, a genuine CQL-add); and (3) any instant written literally as `now` (e.g. a mutation's `at now`), which is `E` because `now` is `E`. `core.temporal.valid_from`, `valid_to`, `observed_at`, and `recorded_at` are authored at creation or stay **ABSENT**, never materialized or defaulted to `E` by the CQL engine (§9.3; CNL is authoritative for the CLC temporal model, CNL §10). **No** field anywhere defaults to a wall-clock read.

**The time-bearing predicate (one rule).** A module is **time-bearing** if and only if, after canonicalization, it contains a construct whose value **would** resolve against `E`: a `now` / `today` / `age(t)`; a `read` omitting **both** travel clauses (each then normalizes to the symbolic `now`, §6.5); a `valid_at` / `recorded_at` operand that is `now` / `today`; **or** a `derive` whose engine-materialized `provenance.at` is the **one** `E`-defaulting stamp (§13.4) — that single stamp is materialized to `E`, so a `derive` is time-bearing on its account. An omitted `core.temporal.observed_at`, `recorded_at`, `valid_from`, or `valid_to` is **not** an `E`-defaulting stamp — each stays ABSENT, not `E` — so omitting any of them does **not** make a mutation time-bearing. A mutation (other than a `derive`) that authors or omits its temporal stamps and uses no `now` / `today` / `age` is **not** time-bearing.

**Declaring `E`.** In **module form**, `E` is carried by a second pragma line

```
%at ts(2026-06-20T00:00:00Z)
```

placed immediately after the `%cql 1.1` version pragma. The `%at` pragma is **REQUIRED if and only if** the module is time-bearing and **FORBIDDEN otherwise** — a required-xor-forbidden static rule, not an optional element. A time-bearing module missing `%at` is a `temporal.evaluation_instant_required` error; a non-time-bearing module carrying `%at` is a `temporal.evaluation_instant_forbidden` error (§17.2). In **embedded / API form**, `E` is supplied by the host out-of-band; this is a host-conformance obligation surfaced at runtime and is not statically checkable from CQL text alone.

Pinning `E` is what makes a query's result, seal, and diagnostics **byte-deterministic** (§4.7, §15, §17.4). Because `E` lives only at the module root in the AST (`now` / `today` are stored as symbolic tokens and `age(t)` as a function call, §16.1), each statement's text → AST → text round-trip is the identity for **any** `E`; only result and seal reproducibility are `E`-relative.

### 4.7 Module execution model and total result order

A module's statements execute **strictly in document order** (MUST). A module executes **atomically**: every mutation in it commits, or none does — on **any** statement error the whole module is rejected with **no** partial effect (MUST). Atomicity is the transaction of the module's single write base (§4.5.1); there is no torn or partial write.

A `read` (or a `derive` source block, §13) observes the **cumulative** effect of all preceding statements in the same module — **read-your-writes** — with visibility resolved through that reading context's own `view` / `valid_at` / `recorded_at` clauses (§6.4–§6.5). A mutation written by an earlier statement is visible to a later reading context **if and only if** that context's source-base set contains the module's write base (§4.5.1); otherwise the mutation is invisible to it. Two mutations may be reordered for canonicalization **only** when they touch disjoint record ids; otherwise document order is authoritative.

**Total result-order determinism.** When `order by` is absent or non-total (§8.5), result rows **MUST** be ordered by the explicit order keys (if any) and then tie-broken by the ascending lexicographic order — the CLC code-point order over each row's canonical serialization (§16.2) — uniformly across the `table`, aggregate, and `canon` / `json` / `yaml` result shapes (§15). `order by` is **not** thereby made mandatory; the tie-break makes every result byte-deterministic regardless. Determinism is scoped to a fixed evaluation instant `E` (§4.6) and a fixed configured-limit set (§17.3): for a fixed `(canonical query text, base snapshot, parameter map, E, configured limits)`, the result bytes, seals, and the precedence-ordered diagnostic set are uniquely determined (§15, §17.4).

## 5. Lexical structure

CQL consumes its lexical foundation — scalar-constructor literals, strings, references, collections, the numeric and temporal models, and the canonical-JSON / C14N rules — from the **Common Lexical Core (CLC)**, defined once in CNL/1.1 and consumed here by reference under the §3.1 digest pin (§3). This section specifies only what CQL **adds** on top of the CLC: the closed CQL keyword set (§5.1), the named comparators and the absence of any symbolic operator (§5.2), the `$` parameter sigil (§5.3), variable names (§5.4), the labeled-end token discipline (§5.5), and the reserved evaluation barewords `now` / `today` (§5.6). The CLC literal forms are **not** restated here (that would create a divergent copy); they are §3.0 and CNL §4.2.

A CQL source tokenizes into keywords, identifiers (variables), references (`@…`), parameters (`$…`), CLC literals (constructor tokens, strings, `none`, lists, maps), named comparators, and punctuation. Whitespace and comments are **parser-inert** separators (CNL §3.2, §20.2): outside string literals, collapsing every run of whitespace to a single space and re-parsing yields a byte-identical AST. Indentation is applied by the canonical printer (§16.4) and is read by no parser. A `#` begins a comment that runs to end of line; this is the one comment form, consumed from the CLC (CNL §3.4).

### 5.1 Keywords (the closed set)

The CQL keyword set is **closed, finite, and enumerated**. Every keyword below is reserved: it **MUST NOT** be used as a variable name, a return alias, or a map key (§5.4), and it lexes as a `KEYWORD` token decidable in isolation. A token outside this closed set that appears in keyword position is a `syntax` error (§17); an out-of-vocabulary word a model might import from a trained language (for example a `SELECT`, a `WHERE`-as-operator, an `elif`) has no production and is rejected.

**Statement keywords** (each opens a top-level statement, each closed by `end <keyword>`):

```
read   assert   supersede   transition   reject   retract   derive   validate
```

**Clause and connective keywords** (used by specific statements; each role is fixed per statement, with no overloading across a single statement):

```
match   start   with   follow   relation   to   from   into   source
filter   where   view   group   by   having   order   ascending   descending
limit   offset   return   as   produce   using   rule   check   assert_that
message   severity   distinct   conformance   at   reason   new   valid_at   recorded_at
```

**Boolean group keywords** (the sole boolean surface; §7.3):

```
all   any   not   end
```

**Reserved evaluation barewords** (§5.6), **the `self` host binding** (§7 / CNL §15.6), and **the closed enumeration values** that appear as closed grammar alternations (directions, views, lifecycle states, conformance levels, return shapes, severities) are likewise reserved words; they are enumerated where each is introduced and are listed together in Appendix A (§22).

Notes and the deliberately **absent** keywords:

- `start with` (two tokens) introduces traversal seeds; `follow relation` (two tokens) introduces a traversal step. These multi-word openers are matched as units and read unambiguously.
- `valid_at` and `recorded_at` are the two **time-travel** clause openers (§6.5); they are first-token-distinct, so a single token classifies the travel axis.
- `source … end source` is the binding-block opener of `derive` (§13); the single-line `from @base:<id>` always names a base and never opens a binding block.
- `conformance` is the validate strictness selector (`at conformance <core|governed|strict>`, §14); it reuses the CNL data-conformance levels (CNL §2.1). There is **no** `level` keyword in CQL/1.1.
- **No symbolic operators and no boolean-connective words.** There is **no** `and` and **no** `or` keyword in CQL/1.1: boolean logic is carried **entirely** by the labeled-end groups `all` / `any` / `not` (§7.3). There is likewise no `none`-group (NOR is written `not all … end all`; §7.3), no `between` (use `at_least` + `at_most`; §7.2), and no `is_one_of` (use `in`; §7.2). These removals are deliberate (one canonical way).
- The CLC bareword `none` (§3.0, CNL §4.2) is a reserved word in CQL as the null literal; it is **not** a boolean group-head.

This single closed set, plus the closed CLC literal vocabulary, is the entire structural vocabulary of CQL/1.1.

### 5.2 Comparators and the absence of symbolic operators

Comparators are **named words** drawn from a closed catalog (§7.2); they are reserved in comparison position. Boolean composition is by the labeled-end groups `all` / `any` / `not` (§7.3). **There is no symbolic operator anywhere in CQL** — no `=`, `==`, `!=`, `<`, `>`, `<=`, `>=`, `&&`, `||`, `!`, `+`, `-`, `/`. This is a core decoding-determinism choice: a model never has to disambiguate `=` (assign versus compare), reconstruct an operator-precedence table, or decide the meaning of an overloaded glyph. Any symbolic operator in operator position is a `lex` error (§17). (The glyphs `(` `)` occur **only** inside a CLC scalar constructor as one contiguous token, CNL §4.2.1; `@` `$` are sigils; `[` `]` `{` `}` `,` `:` `.` are CLC/structural punctuation — none is an operator.)

### 5.3 Parameters

A **parameter** is the sigil `$` immediately followed by a CLC symbol token: `$subject`, `$min_confidence`, `$as_of`. A parameter is a **placeholder** bound by an out-of-band parameter map supplied with the statement; it is **never** substituted as source text and can never introduce a clause, a comparator, or a statement (§18.1). A parameter's type is whatever its bound value is, and type errors surface at bind time. A parameter MAY appear wherever the grammar admits a right-hand operand or a list operand (§7.1, §7.2): as a comparison right operand, a function argument, a list-comparator right operand, an instant in a time-travel clause, a `limit`/`offset` count, or a `start with` seed. A parameter **MAY** also be a comparison **left** operand — the left operand is restricted to `path` / `function-call` / `parameter` (§7.1), so a literal and a reference are excluded but a parameter **is** admitted on the left (e.g. `$min equals f.core.confidence`) — and **MUST NOT** be the declared evaluation instant `E` (§4.6: `E` is `now`/`today`-resolving, never a `$param`).

The `$` sigil makes a parameter **distinct on sight** from a reference (`@…`) and from a variable (a bare lower-snake name). These are the three identifier-bearing sigil classes of CQL, mutually exclusive by their leading character.

### 5.4 Identifiers (variables) and the context-free identifier categories

A **variable** name matches the CLC symbol shape `[a-z][a-z0-9_]*`. A variable is introduced by `as <var>` in a binding clause (`match`, `start with`, `follow … to`) and in `return`, and is referenced as the root of a path (§7.1). A variable carries **no sigil** (it is a bare name), which is exactly why a CLC symbol *value* is never bare — a symbol value is always `sym(…)` (CNL §4.2.1) — so a bare lower-snake token can only ever be a variable (in binding/root position) or a post-dot field/map-key segment (§7.1), never a literal.

**Context-free identifier categories.** A variable name, a return alias, or a map key **MUST NOT** be any member of the closed reserved vocabulary. The barred set is the **union** of:

1. the statement keywords, clause/connective keywords, and boolean group keywords (§5.1);
2. the named comparators (§7.2);
3. the closed enumeration values — directions (`outgoing`, `incoming`, `either`), view names (§6.4), lifecycle states (§6.4 / governance), conformance levels (`core`, `governed`, `strict`), return shapes (`canon`, `json`, `yaml`), and severities (`error`, `warning`);
4. the reserved evaluation barewords (`now`, `today`) and the CLC bareword `none`;
5. the **value-position scalar constructor names** `int`, `dec`, `bool`, `date`, `ts`, `dur`, `sym` and the **schema-position type-expression constructor names** `enum`, `ref`, `list`, `map` (consumed from the CLC, CNL §4.2.1–§4.2.2);
6. the function names of the closed function catalog (§7.4); and
7. the host binding word `self` (§5.5 / CNL §15.6).

Using any of these as a variable, alias, or map key is a `binding` error (§17). §5.1, this paragraph, and Appendix A (§22) state the **same** full set so the three surfaces agree.

**The single-token-of-lookahead parse rule.** A bare reserved scalar word or function name **immediately followed by `(`** is a scalar-constructor / type-expression / function-call head (decided by *which* closed name it is — the value/schema fence and the function catalog are disjoint closed sets, CNL §4.2.2). In **every other** operand position there are **no** bare symbols: a symbol *value* is `sym(…)`, so a dotless bare lower-snake token is a variable root only, and a path always carries at least one `.segment` after its root. Every **post-dot** segment is a field name or a map key — never a constructor or a function-call — so a reserved word *after* a `.` is an ordinary segment, not a keyword. This makes each token's category decidable from a single token of `(`-lookahead, which the LALR(1) parsing class sanctions (§16). CQL statements **MUST NOT** rebind `self`; `self` is host-introduced (§5.5).

### 5.5 The labeled-end token discipline

Every keyword-opened block closes with a **labeled** `end <name>` whose `<name>` repeats the opener; a bare unlabeled `end`, or an `end` whose label does not match the nearest open block, is a `syntax` error (§17). Two closer shapes exist, differing only in line-termination, both mandating the label:

- A **statement or clause block** closes with `end <keyword>` on its own line (`end read`, `end filter`, `end having`, `end return`, `end source`, `end produce`, `end assert`, `end supersede`, `end transition`, `end reject`, `end retract`, `end derive`, `end validate`, `end check`). This closer is line-terminated.
- An **expression-internal boolean group** closes with `end all` / `end any` / `end not` (§7.3). Because a group is mid-expression, this closer carries **no** trailing line terminator — which is what lets the identical token sequence render multi-line (in a module `filter`/`having`) or single-line (in an embedded CNL `check:`), byte-identical after canonicalization (§7.3, §16).

The labeled, opener-echoing closer turns balanced nesting (a counting constraint) into a local string-match a model verifies without a counter, and makes a truncated or dropped block a hard, located error rather than a silently-valid shorter document. This discipline is consumed in spirit from the CLC's labeled-end rule (CNL §4.1) and applied to every CQL block.

### 5.6 The reserved evaluation barewords `now` and `today`

`now` and `today` are reserved **barewords** — they carry no sigil, no quotes, and no constructor — added by CQL on top of the CLC's sole bareword `none`. They are **not** literals: they have no spellable canonical literal form and their type is fixed by the language, not divined from spelling, so they introduce no type-from-spelling ambiguity. They name the **pinned evaluation instant `E`** (§4.6): `now` resolves to `E` (a `ts`), and `today` resolves to the UTC date of `E` (a `date`). They are **never** written with parentheses — `now()` and `today()` are rejected (`now`/`today` are reserved words, not functions; §7.4) — and they are **never** a function name, a variable, an alias, or a map key (§5.4). A `now`/`today` may appear wherever an instant is admitted: a time-travel clause operand (§6.5), a comparison right operand (§7.1), or a function argument that takes an instant (§7.4). The declared evaluation instant `E` itself is a `ts(<utc>)` carried by the module pragma `%at` (§4.6); `now`/`today` *reference* `E` but are not how `E` is *declared*.

The complete closed bareword set in CQL/1.1 is therefore exactly **`{ none, now, today }`**: `none` is the CLC null literal (consumed, CNL §4.2); `now` and `today` are the two query-only evaluation barewords added here. No other bareword exists — and in particular **no bare number, date, boolean, or symbol** is ever a value (each is a constructor, §3.0), and **`true` / `false` are not bare operands** (a boolean operand is `bool(true)` / `bool(false)`; bare `true`/`false` survive only as the canonical argument *inside* `bool(…)`, CNL §4.2.1).

## 6. The data model as seen by queries

A query sees exactly the model the CLC object model (CNL §14.1) presents: an immutable `core`, a mutable `status`, the dual `assertion` + `content` representation, the bi-temporal axes, provenance, and the governance lifecycle. Nothing in CQL can produce or observe a state CNL cannot represent. This section fixes the **graph view** (§6.1), the **logical record view** that path navigation roots in — **fully-qualified paths only** (§6.2), map/list navigation (§6.3), the **governance views** (§6.4), the **bi-temporal travel axes** (§6.5), and the **pinned evaluation instant `E`** (§6.6) against which `now`/`today` and every otherwise-defaulting instant resolve.

### 6.1 Records are nodes; references and relations are edges

A Canonbase presents to CQL as a directed, labeled graph:

- **Nodes** are Canon records, identified by `@ns:id` (CNL §6.1).
- **Reference edges** are any `ref`-typed value inside a record (for example a `fact`'s `core.content.subject_ref`, an `episode`'s `core.content.participants`). They are navigable by path (§7.1) and resolvable with `resolve` (§7.4, §7.6).
- **Relation edges** are `relation` records (CNL §9.2): first-class, typed (`core.content.type`), explicitly directed (`core.content.directed`, a required `bool` with no inferred default, CNL §9.2), carrying `core.content.from` and `core.content.to` (both any-kind `ref` endpoints; CNL §9.2 types them `ref` and CNL §15.7 admits any target kind, not only `@entity:`). The `follow relation` clause (§8.3) traverses these, bounded by the processor limits of §18.3.

A reference into an origin namespace (`trace`, `source`, `agent`, `tool`, `external`) is **not** a graph node a traversal can resolve to a record in the same way a Canon-kind reference is; `resolve(@external:…)` yields `none` and never performs I/O (§7.6, §18.5).

### 6.2 The logical record view (path root shape) — fully-qualified only

For path navigation, CQL exposes each record through a **logical view** that makes the immutable substance and the governance envelope addressable through **fully-qualified paths only**. Given a variable `f` bound to a record, the **sole** legal path spellings are:

| Path | Resolves to |
|---|---|
| `f.id` | the record's reference `@ns:id` (the one universal id accessor) |
| `f.kind` | `core.kind` (the one universal kind accessor) |
| `f.core.<field>` | a field directly inside `core` — `f.core.assertion`, `f.core.confidence`, `f.core.salience`, `f.core.tags`, `f.core.labels`, `f.core.seal` |
| `f.core.content.<field> …` | fields inside `core.content` (typed by kind, CNL §9) |
| `f.core.temporal.<field>` | `core.temporal.*` — `valid_from`, `valid_to`, `observed_at`, `recorded_at` (CNL §10) |
| `f.core.provenance.<field>` | `core.provenance.*` — `method`, `by`, `at`, `sources`, `rationale`, and `derivation.from` / `derivation.rule` / `derivation.query` (CNL §11) |
| `f.status.<field>` | a field directly inside `status` — `f.status.state`, `f.status.supersedes`, `f.status.superseded_by`, `f.status.superseded_at`, `f.status.lifecycle`, `f.status.signed_by`, `f.status.signature`, `f.status.algorithm` (CNL §8.4) |

**Fully-qualified is the sole legal surface.** There is **no** bare-name shortcut and **no** bare-path normalization. Exactly two universal accessors exist as un-prefixed spellings — `f.id` and `f.kind` — and they are the **only** un-prefixed forms: `f.core.id` and `f.core.kind` are rejected (use `f.id` / `f.kind`). **Every** other `core` field MUST be written `f.core.<field>` and **every** `status` field `f.status.<field>`. A bare `f.state`, `f.content.<x>`, `f.assertion`, `f.confidence`, `f.temporal.<x>`, or `f.provenance.<x>` is a `binding` error — `binding.fully_qualified_required` (§17.2) — there is no implicit resolution order to reason about, because there is no implicit resolution. These paths are grammatically well-formed (they parse), so the violation is decidable only at the binding stage, never at syntax; there is no `syntax.*` code for non-qualification. Because paths are fully-qualified at the surface, the canonical AST (§16) records exactly the spelled path; surface and AST never diverge, and two queries that mean the same thing have byte-identical ASTs.

A path that navigates into a missing optional field yields `none` (navigating into an absent optional field is never itself an error; test presence with `is_none` / `is_not_none` / `exists`, §7.2). This logical view is exactly why a CNL Composition `check:` can write `count(self.core.content.tasks)` — `self.core.content.tasks` is the fully-qualified path to that field (CNL §15.6); there is no bare `self.content.tasks` form.

The producer/actor key in `core.provenance` and in every governance transition is **`by`** (CNL §11.2): `f.core.provenance.by` is the producer of substance; a transition's actor is the transition's `by`. There is no `agent` field key — only the `@agent:` reference *namespace* survives (CNL §6.2).

### 6.3 Map and list navigation

- **Map access by key:** `f.core.content.qualifiers.since` reads the key `since` of the `qualifiers` map. A map key is a CLC symbol (CNL §4.3.1); it is the post-dot segment, written bare (it is a field/map-key name, never a `sym(…)` value, §5.4).
- **No positional indexing.** List membership and size use comparators and functions, never index syntax: there is **no** `[0]`. Use `contains` / `in` (§7.2), `count` / `length` (§7.4), or the `any` / `all` boolean groups (§7.3). A model therefore never miscounts an index.

### 6.4 Governance views

The `view` clause selects which records are in scope **before** filtering. Each view name is drawn from a **closed grammar alternation**; a value outside the menu is a `syntax` error (§17). An omitted `view` clause normalizes to the explicit `view effective` in the canonical AST, so omitted and explicit surfaces are byte-identical ASTs — there is no inferred meaning carried by omission.

The view names are computed over the CNL **closed seven-state set** `{ submitted, waiting_room, proposed, canonical, rejected, retracted, superseded }` (CNL §12.1). Note that CNL/1.1 records **two** distinct terminal withdrawal outcomes — `rejected` (a not-yet-accepted claim, declined) and `retracted` (an already-recorded claim, withdrawn as erroneous) — produced by the two non-overlapping CQL operations `reject` and `retract` respectively (CNL §12.2; §11–§12 of this spec).

| `view` | Records in scope |
|---|---|
| `effective` | **(default)** `status.state` equals `canonical` **and** not excluded by the CNL §12.6 accepted-replacement closure: there is **no** chain of resolved `supersedes` edges reaching the record whose **head** is a `canonical` record and whose **every intermediate** is `canonical` **or** `superseded` (a `reviewing` / `rejected` / `retracted` relay **or** head does **not** exclude). CNL §12.6 is the authoritative total membership predicate; CQL invents no view semantics of its own. The current truth. |
| `canonical` | `status.state` equals `canonical` — records whose **current** stored `status.state` is `canonical`: live-canonical records, plus cross-base-superseded predecessors whose in-base state has not yet been materialized to `superseded` (CNL §12.4). It does **not** include same-base-superseded records, whose mandatory stored state is `superseded` (CNL §12.4); to retrieve every record that was **ever** accepted, use `view canonical` together with `view superseded` (`superseded` is reachable only from `canonical` per CNL TM-1 / §11.1, so every superseded record was once canonical). |
| `proposed` | `status.state` equals `proposed`. |
| `waiting_room` | `status.state` equals `waiting_room`. |
| `submitted` | `status.state` equals `submitted`. |
| `pending` | `status.state` in `{ submitted, waiting_room, proposed }` (everything under review — the three reviewing states, CNL §12.1). |
| `rejected` | `status.state` equals `rejected` (declined, not-yet-accepted; cause `not_accepted`). |
| `retracted` | `status.state` equals `retracted` (withdrawn as erroneous; cause `erroneous`). |
| `superseded` | `status.state` equals `superseded`. |
| `all` | every record in every state, with full history. |

The view menu is exactly these ten names. There is **no** combined "withdrawn" view spanning `rejected` and `retracted`: the two are distinct recorded outcomes (CNL §12.2) and are selected by distinct view names, preserving the machine-visible `reject`/`retract` non-overlap.

A record's governance `state` is **always present and explicit** (CNL §2.1, §12.1): there is no inferred state, no `meta.default_state`, and no silent default. Views are therefore computed against the record's own explicit `status.state`; the view membership verdict for any resolved record is total and identical at every CNL conformance level (CNL §12.6/§12.7).

### 6.5 The bi-temporal travel axes

CQL travels both temporal axes defined in CNL §10, independently and composably with `view`. The two travel clauses are **first-token-distinct**, so a single opening token classifies the axis:

- **`valid_at <instant>`** — *valid-time* (world-truth) travel. Keep records whose claim was true in the world at `<instant>`: `core.temporal.valid_from at_most <instant>` **and** (`core.temporal.valid_to is_none` **or** `core.temporal.valid_to greater_than <instant>`). An absent `valid_from` is treated as unbounded-early ("not stated", CNL §4.4); `valid_to: none` is the explicit open interval (CNL §10).

**The valid-time interval-overlap predicate.** Two records' validity intervals **overlap** iff `max(A.valid_from, B.valid_from)` is **strictly less than** `min(A.valid_to, B.valid_to)`, where an absent `valid_from` is `-∞` and a `valid_to` that is `none` or absent is `+∞`. The comparison is strict `<` — the intervals are half-open `[from, to)` — so two intervals that share **only** an endpoint (record A's `valid_to` equal to record B's `valid_from`) do **not** overlap, and two fully-unbounded records overlap with everything. This is consistent with the half-open point-travel rule above (a point `valid_to greater_than <instant>` excludes the upper endpoint). This single predicate is the one referenced by the `contradictions` built-in check (§14.2).

- **`recorded_at <instant>`** — *transaction-time* (belief) travel. Reconstruct the records whose transaction-time interval **contains** `<instant>`: keep records whose author-supplied `core.temporal.recorded_at` is present and `at_most <instant>` (`recorded_at` is author-supplied-or-ABSENT, never engine-materialized, §9.3) **and** that had not yet been superseded **as of `<instant>`** — `status.superseded_at` is **absent** or **strictly greater than** `<instant>` (the transaction-time **end** is `status.superseded_at`; a record superseded *after* `<instant>` was still believed-current at `<instant>` and is therefore kept; CNL §12.4). A record whose `recorded_at` is **ABSENT** ("not stated", CNL §4.4) has an unbounded-early transaction-time start and is therefore **kept** for every `<instant>` — the transaction-time parallel to an absent `valid_from`.

  **Composing `recorded_at` with `view effective` is an as-of-`<instant>` reconstruction, not a present-instant verdict.** `recorded_at` reconstructs the transaction-time slice only via `status.superseded_at`, the **single** transaction-time end the bi-temporal model stamps (CNL §8.4). The default `view effective` membership (§6.4) is otherwise computed over each record's **present** stored `status.state` and the **present** supersedes-closure — it carries **no** transaction-time parameterization. To honestly answer "what did we believe was true at `<instant>`?", the effective-view membership **must also be evaluated as-of `<instant>`**: a record canonical-and-effective at `<instant>` but **now** retracted/rejected was still believed-effective at `<instant>`, and a record merely `proposed` at `<instant>` that only later reached `canonical` was **not** yet believed at `<instant>` — distinctions the present-state view cannot make, because `reject`/`retract`/`advance` write their instant only into the optional lifecycle `transition.at` (which neither the view nor this predicate consults, CNL §8.4), not into a queryable transaction-time end. So `recorded_at <instant>` precisely yields **which records' transaction-time interval contains `<instant>`** (recorded by `<instant>`, not superseded by `<instant>`); the full historical-belief question is answered only to the extent the effective-view membership is itself reconstructed as-of `<instant>`, and is **not** answered by composing the as-of-`<instant>` travel with the present-instant effective view.

`<instant>` is a `date(…)` / `ts(…)` literal, the bareword `now` or `today` (§5.6), or a `$param` (§5.3). The two clauses MAY both appear, pinning valid-time and transaction-time independently — the full bi-temporal query. With **neither** clause present, the read evaluates at **valid-time `E` and transaction-time `E`** (the pinned evaluation instant, §6.6): an omitted `valid_at` / `recorded_at` normalizes to the **symbolic** node `{ "instant": "now" }` in the canonical AST — byte-identical to an explicit `valid_at now` / `recorded_at now`, never an `E`-resolved concrete `ts`. The statement sub-AST therefore stays `E`-independent, so `parse(print(A)) == A` for any `E` (§16.1), and resolution to `E` happens only at evaluation. Omitted and explicit-`now` surfaces are byte-identical, and the present-instant default carries no inferred ambient-clock meaning. A `date` instant is widened to `T00:00:00Z` for comparison, and a `ts` normalizes to UTC before comparison; only a non-instant category mix is a `type` error (the cross-type `date`↔`ts` order is well-typed, consumed from the CLC temporal model, CNL §4.2.3, §10).

**The one `date`→`ts` widening rule.** A `date`-valued instant is widened to its `T00:00:00Z` UTC `ts` at **every** position where it meets a `ts`-typed slot — **comparison and materialization alike**, the **single** rule for both. In a comparison position the widening makes the cross-type `date`↔`ts` order well-typed (above). In a **write / materialization** position the same widening applies: a mutation `at`-clause written as a `date` — `at today` (which resolves to a `date`, §5.6) or `at date(…)` — materializes into a `ts`-typed governance field (`status.superseded_at`, `transition.at`, `provenance.at`, each a `ts` in CNL §8.4, §11, §12) as its `T00:00:00Z` UTC `ts`, so the stored governance instant is always a well-typed `ts` and the strictly-increasing-`at:` lifecycle invariant (CNL §12.3.2) and transaction-time travel see a single temporal type. The widening is one-directional: a `date` widens into a `ts` slot, never the reverse (a `ts` is **never** narrowed to a `date` on a write). The mutation sites (§10.4, §11.2, §12.2) reference this rule rather than restating it.

### 6.6 The pinned evaluation instant `E`

The **normative declaration mechanics** of `E` — the `%at` pragma, the time-bearing predicate, and the required/forbidden conditions — are §4.6; this subsection states how `E` is *seen by a query*, i.e. its role in the data-model views above. The two are consistent and §4.6 governs on the mechanics.

Every module or statement execution resolves against **exactly one** evaluation instant `E`, a single UTC `ts`, declared as a required input — **never** read from an ambient clock (CNL parsing performs no clock I/O, CNL §6.5; CQL inherits this discipline). `E` fixes the meaning of every otherwise-time-dependent construct the data-model views expose:

- `now` resolves to `E`; `today` resolves to the UTC date of `E` (§5.6).
- `age(t)` is measured from `t` to `E` (§7.4); a future `t` yields a negative `age`.
- A read with neither `valid_at` nor `recorded_at` evaluates at valid-time `E` and transaction-time `E` (§6.5).
- **Closed E-default rule.** CNL defines **no** core field that defaults to "the current instant": `observed_at`, `valid_from`, `valid_to`, and `recorded_at` are each OPTIONAL, author-supplied-or-ABSENT, and CNL §8.5/§10 forbids any tool from reconstructing, materializing, or fabricating them (CNL is authoritative for the CLC temporal model) — an omitted one stays **ABSENT** ("not stated"), it does **not** default to `E` (§9.3). The **only** `E`-defaulting constructs are (1) the explicit evaluation barewords `now` / `today` / `age(t)` (`now = E`, `today = UTC date of E`, `age` measured to `E`), and (2) the single CQL-add: a `derive`'s engine-materialized `core.provenance.at`, which is `E` (§13.4). No field anywhere defaults to a wall-clock read. `E` is identical for every statement in a module.

**Where `E` comes from (summary; §4.6 is normative).** In **module form**, `E` is carried by a second pragma line `%at ts(<utc>)` immediately after the `%cql 1.1` version pragma, present iff the module is *time-bearing* and forbidden otherwise (§4.6, errors `evaluation_instant_required` / `evaluation_instant_forbidden`, §17). In **embedded / API form**, `E` is supplied by the host out-of-band (a host-conformance obligation surfaced at runtime, not statically checkable from CQL text alone, §4.6). For the data-model view the only facts that matter are: `E` is a single literal `ts(<utc>)` (the CLC `ts(…)` form, §3.0); `E` is **never** a `$param` and **never** `now` / `today` (those *reference* `E`, they do not *declare* it); and `E` is identical for every statement and every view computation in a module.

Pinning `E` is what makes a query's result, seal, and diagnostics **byte-deterministic**: for a fixed canonical text, base snapshot, parameter map, `E`, and configured-limit set, the result bytes are uniquely determined (§15). `E` carries the temporal monotonicity tolerance for same-module supersession (a predecessor and a `with new` successor sharing the supersession event instant `E` — the predecessor's `status.superseded_at`, bound `≤ E` — is legal, ties breaking by document order; CNL §13.2, §12.4).

## 7. The path and expression language

This section defines the **path and expression language** of CQL/1.1: the language of paths (§7.1), the closed named comparator catalog (§7.2), the labeled-end boolean group surface (§7.3), the closed function catalog with total semantics (§7.4), the none-operand rule (§7.5), and the graph-function evaluation model and bounds (§7.6). This language is the **single** boolean and value sublanguage of CQL: it is assembled identically inside a module `filter`/`having` block (§8), inside a `derive` source block (§13), inside a `validate` `check rule` `where`/`assert_that` (§14), and inside a CNL Composition `check:` field (CNL §15.6, §4.1). There is exactly **one** surface for it, grammatical both multi-line and single-line (§7.3), so the same expression renders byte-identically after canonicalization (§16.4) wherever it appears.

The language consumes its values from the Common Lexical Core (§3.0): every scalar literal is a self-typing constructor (`int(…)`, `dec(…)`, `bool(true)`/`bool(false)`, `date(…)`, `ts(…)`, `dur(…)`, `sym(…)`), strings are double-quoted, `none` is the sole bare null literal, and references are the three CNL §6.1 shapes `@ns:id` / `@base::ns:id` / `@composition:id/M.N` (the last only ever an opaque reference value, never a `from`/`into` base operand or navigable id). It adds **no** literal form of its own. It has **no symbolic operator** of any kind (§5.2) and **no boolean-connective word** (`and`/`or` do not exist in CQL/1.1, §5.1): boolean composition is carried **entirely** by the labeled-end groups `all` / `any` / `not` (§7.3).

### 7.1 Paths and operands

A **path** navigates the logical record view (§6.2), maps, and sub-blocks, rooted at a variable, a parameter, or a reference. A path **MUST** carry at least one dotted segment after its root: there is no dotless path.

```
path        = root , "." , segment , { "." , segment } ;
root        = variable | parameter | reference ;
segment     = symbol-token ;     # a field name or a map key, written bare
```

Here `symbol-token` is the CLC symbol shape `[a-z][a-z0-9_]*` (CNL §4.2.1), written **bare** in the post-dot position because it is a field/map-key *name*, never a `sym(…)` *value* (§5.4). Examples of legal paths: `f.core.content.subject_ref`, `f.core.confidence`, `f.status.state`, `f.core.temporal.valid_from`, `f.id`, `f.kind`, `r.core.content.from`, `$plan.core.content.tasks` (a parameter bound to a record), `@plan:x.core.content.goal` (a reference navigated directly). Paths are **fully-qualified only** (§6.2); a bare `f.state`, `f.content.x`, `f.assertion`, or `f.confidence` is a `binding` error (§17). A path that navigates into a missing optional field yields `none` (§6.2); navigating into an absent optional field is never itself an error (test presence with `is_none` / `is_not_none` / `exists`, §7.2).

There is no positional indexing: `f.core.content.tasks.0` is rejected, because `0` is not a CLC `symbol-token` (the segment lexer requires `[a-z]…`; a leading digit is a `syntax` error). List membership and size use comparators and functions (§6.3, §7.2, §7.4), never an index.

**Operands.** There are two operand positions, with two distinct closed grammars. This asymmetry is the keystone that makes the boolean sublanguage single-token-decidable (§7.2, §16).

- A **right operand** (`operand`) is the value an atom is tested *against*. It is the widest position and admits every value source:

  ```
  operand  = literal | path | parameter | reference | function-call | instant-word | bound-var | direction ;
  direction = "outgoing" | "incoming" | "either" ;
  ```

  where `literal` is a CLC literal — a scalar constructor (`int(…)` … `sym(…)`), a double-quoted string, the bare `none`, a list, or an inline map — and is **disjoint** from `reference` (a `reference` is its own alternative, not a literal, §3.0) and from `instant-word` (the reserved evaluation barewords `now` / `today`, §5.6, are their own alternative, not literals). A `bound-var` is a bare binding variable as a whole-record operand; it is legal only in a function argument or a return item (§7.4, §8.5), never as a left operand. A `direction` is the closed `outgoing | incoming | either` bareword enum (§5.1), hoisted here as an `operand` alternative **only** so the generic `function-call` production has a production for `degree`'s second argument (§7.4.3, §20.2); its three words are reserved barewords, FIRST-disjoint from every other operand alternative (a bare reserved word, never a `variable` / `path` root / `literal`), so the grammar stays conflict-free under LALR(1) (§20.11). A `direction` operand is admitted by the grammar in any `operand` slot, but is well-typed **only** as `degree`'s `dir` argument; a `direction` in any other operand position is a static `type.function_type` error (§7.4.3), not a syntax error. These disjoint alternatives are exactly what keep the grammar conflict-free under LALR(1) (§20.11): a `reference` reduces unambiguously to the `reference` alternative, and a bare `variable` is a `bound-var` or the root of a `path`, decided at the following `.` token.

- A **left operand** (`left-operand`) is the thing an atom *is about*. It is **restricted** to a closed three-alternative set:

  ```
  left-operand = path | function-call | parameter ;
  ```

  A `literal` and a `reference` are **excluded** from the left position. You filter on a path, an aggregate, or a parameter, and compare it to a literal or a reference on the right — never the reverse. A null test is written with the unary `is_none` / `is_not_none` / `exists` over the left operand, never as `none equals <path>`. Negative examples (each a `syntax` error, §17, code `left_operand_restricted`):

  ```
  none equals f.core.confidence        # rejected: literal in left position
  int(5) equals f.core.confidence      # rejected: literal in left position
  bool(true) equals f.core.flag        # rejected: literal in left position
  @entity:freddy equals f.core.id      # rejected: reference in left position
  ```

  The canonical spellings are `f.core.confidence is_none`, `f.core.confidence equals int(5)`, `f.core.flag equals bool(true)`, and `f.core.id equals @entity:freddy`. Because every member of `left-operand`'s FIRST set is a `variable` / `$param` / `@ref` / function-name token, and **none** of those is a boolean group-head (`all` / `any` / `not`, §7.3), the `comparison` alternative of `condition` is provably disjoint from the `group` and `not-group` alternatives — `condition` is decided from a single token, and the grammar loads conflict-free under LALR(1) (§20).

The `references` comparator (§7.2) therefore always has a **path** on its left (a reference value is reached by navigating to it), as every example in this specification does; a bare `@ns:id references @ns:id` form does not exist.

### 7.2 The closed named comparator catalog

A **comparison** (a boolean atom) pairs a left operand with a **named** comparator drawn from a **closed, finite catalog**. There are **no symbolic operators** anywhere (§5.2): no `=`, `==`, `!=`, `<`, `>`, `<=`, `>=`. Each comparator is reserved in comparison position (§5.1). The catalog is partitioned by **arity** into three disjoint groups, and arity is decidable from the comparator token alone (a fixed prefix), which is what makes the whitespace-delimited boolean sublanguage of §7.3 single-token-decidable:

```
comparison      = left-operand , binary-comparator , operand          # binary
                | left-operand , unary-comparator                      # unary
                | left-operand , list-comparator , list-operand ;      # list
binary-comparator = "equals" | "not_equals" | "greater_than" | "at_least"
                  | "less_than" | "at_most" | "contains" | "not_contains"
                  | "starts_with" | "ends_with" | "matches" | "references" ;
unary-comparator  = "exists" | "is_none" | "is_not_none" ;
list-comparator   = "in" | "not_in" ;
list-operand      = list | parameter ;
```

There is **no** `between` comparator (use `at_least` together with `at_most`) and **no** `is_one_of` comparator (use `in`). These removals are deliberate — exactly one canonical way. The complete catalog, with arity and total semantics, is:

| Comparator | Arity | Applies to (left / right) | True when |
|---|---|---|---|
| `equals` | binary | any / any | The two values are data-equal under the CLC canonical-JSON equality (§16.2, CNL §13.4). `int` and `dec` are distinct types: `int(1)` is **not** `equals` `dec(1.0)`. Likewise a `date` is **never** `equals` a `ts`, even when order-equal under the ordered comparators: their canonical projections are distinct byte sequences (a date string vs a UTC timestamp string, §16.1), so `equals` is type-aware; to compare a `ts` to a `date` by day, project with `date_of(...)` first. References are equal iff they are identical under the CNL §13.4 rule 7 canonical reference identity (a self-base reference normalized to `@ns:id` per CNL §6.1, a cross-base reference preserved as `@base::ns:id`), which yields exactly the intended cross-base-aware equivalence. |
| `not_equals` | binary | any / any | The negation of `equals`. |
| `greater_than` | binary | ordered / ordered | Strict order. The ordered domains are: `int`/`dec` (mixed `int`/`dec` is the exact arbitrary-precision numeric comparison, §16.2); `date`/`ts` (a `date` widens to `T00:00:00Z`, a `ts` normalizes to UTC, §6.5); `dur`. Any other operand category, or a category mix outside `{int,dec}` and `{date,ts}`, is a `type` error. **Strings are not ordered** (a string operand to an ordered comparator is a `type` error; string order is reached only via `order by` and the §15 tie-break, §7.4). |
| `at_least` | binary | ordered / ordered | Non-strict order (`greater_than` or `equals`). Same domains and same type rule as `greater_than`. |
| `less_than` | binary | ordered / ordered | Strict order, the converse of `greater_than`. |
| `at_most` | binary | ordered / ordered | Non-strict order, the converse of `at_least`. An inclusive range is `x at_least <lo>` and `x at_most <hi>` (there is no `between`). |
| `contains` | binary | string→string, list→any | `s contains t`: `t` is a contiguous code-point substring of string `s` (NFC code points, §7.4). `l contains x`: `x` is data-equal to some element of list `l` under §16.2 canonical-JSON element equality (a `none` list element matches only a `none` right operand `x`; a `none` operand `x` is `none_operand`, §7.5). The left operand category fixes which: string vs list; any other left category is a `type` error. |
| `not_contains` | binary | string→string, list→any | The negation of `contains`, same domains. |
| `starts_with` | binary | string / string | `s starts_with p`: string `s` has `p` as a code-point prefix (NFC code points). |
| `ends_with` | binary | string / string | `s ends_with p`: string `s` has `p` as a code-point suffix (NFC code points). |
| `matches` | binary | string / string | `s matches r`: the **whole** of string `s` matches the regular expression `r`, where `r` is a string literal **or** a `$param` bound to a string, in the bounded RE2-subset of §18.3 (linear-time, no backreferences, no lookaround), evaluated over NFC code points with ASCII-pinned `\d`/`\w`/`\s` and the forbidden constructs `(?i)` and `\p{…}` (§18.3). The §18.3 subset is enforced at compile time **identically** at either site — at the regex-literal site for a literal, or at param-bind time for a `$param` — so a parameterized regex is compiled and bounded exactly like a literal (no ReDoS); a forbidden bound regex is `type.parameter_regex` (§17.2). |
| `references` | binary | path (to a ref) / reference | `r references @ns:id`: the reference value at the left path resolves to the **same** target as the right reference, under the CNL §13.4 rule 7 canonical reference identity (a self-base reference normalized to `@ns:id` per CNL §6.1, a cross-base reference preserved as `@base::ns:id`), which yields exactly the intended cross-base-aware equivalence. The left is always a path (§7.1). |
| `in` | list | any / list | `x in [ … ]`: `x` is data-equal to some element of the right list under §16.2 canonical-JSON element equality (where `none` is the JSON `null` value), **not** the §7.5-guarded `equals` comparator. The right operand is a `list` literal or a `$param` bound to a list; symbol-enum membership is written `sym(x) in [ sym(a), sym(b) ]`. A `none` **element** of the right list is a comparable value (raises no `none_operand`), matches only a `none`-valued operand, and never matches a non-`none` operand; a `none` **operand** `x` (or `x in none`) is `none_operand` (§7.5). |
| `not_in` | list | any / list | The negation of `in`, same domains. |
| `exists` | unary | path | The left path resolves to a present, non-`none` value. |
| `is_none` | unary | path | The left path is absent (navigated into a missing optional field) or resolves to `none`. The negation of `is_not_none`. |
| `is_not_none` | unary | path | The left path is present and not `none`. The negation of `is_none`. |

There are no other comparators and no symbolic operators. A comparator applied to an incompatible operand category is a `type` error (§17); a comparator applied with the wrong arity (for example a `unary-comparator` given a right operand, or a `list-comparator` given a non-list right operand) is a `type` error, code `comparator_arity` (§17). The unary comparators take a `left-operand` and **no** right operand; because `exists` / `is_none` / `is_not_none` are reserved words and a `left-operand` never ends inside another `left-operand`, the boundary between one comparison atom and the next sibling is single-token-decidable (§7.3).

**Negative examples** (each a defined rejection, §17):

```
f.core.confidence between dec(0.1) and dec(0.9)   # syntax: `between` does not exist (use at_least + at_most)
p.core.content.polarity is_one_of [ sym(a) ]      # syntax: `is_one_of` does not exist (use in)
f.core.confidence equals 0.9                        # syntax: bare decimal (use dec(0.9))
f.core.assertion greater_than "abc"                 # type: strings are not ordered
f.core.content.subject_ref equals @entity:freddy is_none   # syntax: trailing unary on a complete binary atom
```

### 7.3 The labeled-end boolean group surface

Boolean composition is carried by exactly **three** group heads — `all`, `any`, `not` — each closed by a **labeled** `end <head>`. There is **no** `none`-group: NOR is written `not any … end any` wrapped in nothing, and `none { … }` does not exist. There are **no** braces (the glyphs `{` `}` are the CLC inline-map literal only, §3.0). There is **no** inline-precedence form, **no** `and`/`or` connective, and **no** parenthesized grouping anywhere. This is the **single** boolean surface; there is no second form to reconcile.

A **condition** is a comparison atom or a group:

```
condition       = comparison | group | not-group ;
condition-seq   = condition , { condition } ;            # one or more, whitespace-separated
group           = group-head , condition-seq , end-group ;
group-head      = "all" | "any" ;
end-group       = "end" , group-head ;
not-group       = "not" , condition , end-not ;          # exactly one child
end-not         = "end" , "not" ;
```

Semantics (each total, §16, §17):

- `all <c1> <c2> … end all` is `true` iff **every** child condition is `true` (logical AND). A body **MUST** contain at least one condition; an empty `all … end all` is a `syntax` error (code `empty_group`).
- `any <c1> <c2> … end any` is `true` iff **at least one** child condition is `true` (logical OR). A body **MUST** contain at least one condition; an empty `any … end any` is a `syntax` error.
- `not <c> end not` is `true` iff its **single** child condition is `false` (logical NOT). A `not` group takes **exactly one** child; zero children or two-or-more children is a `syntax` error (code `not_group_arity`). NOR over a set is therefore `not any <c1> <c2> … end any end not`, and NAND is `not all <c1> <c2> … end all end not` — both built from the three heads, with no dedicated `none`-group.

**Sibling combination (the one implicit rule, §7.5).** Direct sibling conditions inside a `filter`, a `having`, a `where`, an `assert_that`, a `derive` source `filter`, or a CNL `check:` body — that is, any `condition-seq` that is **not** itself the body of an explicit `all`/`any`/`not` group — are combined with **`all`** (logical AND). The canonical AST (§16.1) always records the explicit `all` node, so a bare multi-condition body normalizes to an `all` group and there is no hidden precedence to reason about (a single-condition body normalizes to that one condition, with no wrapping `all`).

**Whitespace-delimited, dual-rendering.** The boolean sublanguage is whitespace-delimited: a `condition-seq` separates siblings by whitespace (which includes newlines, §5), and the group closers `end all` / `end any` / `end not` carry **no** trailing line terminator (they are mid-expression, §5.5). Consequently the **identical** token sequence is grammatical both multi-line — as in a module `filter`/`having`/`where`/`assert_that` and a `derive` source `filter` — and single-line, as in a CNL Composition `check:` field whose value is a `condition-seq` containing no line terminator (CNL §15.6). After canonicalization (§7.3.1, §16.4) the two render byte-identically. A `check:` value that contains a line terminator is a `syntax` error (code `check_field_multiline`, §17); the companion CNL spec enforces the matching single-line constraint on the carried `rule.check` payload at the string level (CNL §15.6.1, routing a multi-line check to `CNL-REFERENCE-CQL-PAYLOAD-MALFORMED`), so the two string-level gates provably agree across the boundary.

Worked single-condition body (a complete `filter`, AND-by-default is vacuous over one child):

```
filter
  f.core.content.subject_ref references @entity:freddy
end filter
```

Worked multi-condition body with a nested `any` group (siblings AND-ed, the `any` is OR):

```
filter
  f.core.content.subject_ref references @entity:freddy
  any
    f.core.content.predicate equals sym(resides_in)
    f.core.content.predicate equals sym(works_in)
  end any
  f.core.confidence at_least dec(0.7)
end filter
```

Worked NOR, expressed as `not any … end any end not` (there is no `none`-group):

```
filter
  not
    any
      f.core.content.predicate equals sym(rumor)
      f.core.confidence less_than dec(0.3)
    end any
  end not
end filter
```

The same three-condition `filter` body above, written single-line as a CNL `check:` value (byte-identical token sequence, whitespace collapsed, no line terminator):

```
check: all f.core.content.subject_ref references @entity:freddy any f.core.content.predicate equals sym(resides_in) f.core.content.predicate equals sym(works_in) end any f.core.confidence at_least dec(0.7) end all
```

Here the host CNL `check-field` production (CNL §15.6) wraps the embedded `condition-seq` in the implied `all` explicitly in the canonical text, because a `check:` value renders the §16.4-canonical form of its boolean AST, and the AST of a multi-condition sibling body is an `all` group (§7.5).

**Negative examples** (each a defined rejection, §17):

```
all f.core.confidence at_least dec(0.7) end any   # syntax: end-group head mismatch (end_label_mismatch)
all end all                                        # syntax: empty group body (empty_group)
not f.core.flag equals bool(true) f.core.flag2 equals bool(true) end not   # syntax: not-group arity (not_group_arity)
none f.core.x is_none end none                     # syntax: `none` is not a group-head (no none-group)
f.core.x equals int(1) and f.core.y equals int(2) # syntax: `and` is not a CQL token (use all … end all)
```

#### 7.3.1 Canonical serialization of a boolean expression

A boolean expression has exactly **one** canonical text form (§16.4), independent of how it was authored:

- Tokens are separated by a **single** space; there is no other inter-token whitespace and no line terminator inside the expression.
- A group renders `<head> <child> … end <head>`, its children in the canonical sibling order pinned by §16.2 (the children of the commutative heads `all` and `any` are sorted by the canonical-JSON byte sequence of each child sub-AST, so author order never leaks; a `not` group has one child, so its order is moot).
- A single comparison renders bare (no wrapping group).
- A multi-condition sibling body that is not an explicit group renders wrapped in `all … end all` (the §7.5 implied AND made explicit).

Because canonicalization sorts commutative group children, two expressions that differ only in the author's ordering of `all`/`any` siblings produce byte-identical canonical text and byte-identical ASTs (§16.2). This is what lets a model self-check a generated condition by round-tripping text → AST → text (§16.4).

### 7.4 The closed function catalog and total semantics

CQL/1.1 has a **closed, finite** function catalog and **no user-defined functions, no loops, no recursion, no assignment, and no control flow**. A function call is a closed function name immediately followed by `(`, its arguments comma-separated (no trailing comma):

```
function-call   = fn-name , "(" , [ operand , { "," , operand } ] , ")" ;
fn-name         = aggregate-name | scalar-fn-name ;
aggregate-name  = "count" | "count_distinct" | "sum" | "avg" | "min" | "max"
                | "any_true" | "all_true" | "collect" ;
scalar-fn-name  = "year" | "month" | "day" | "date_of" | "age" | "duration_between"
                | "lower" | "upper" | "length" | "concat" | "substring"
                | "resolve" | "exists_path" | "degree" | "round" | "abs" ;
```

**Argument-count (arity) rule.** The generic `function-call` production admits any argument count; the exact required count of every catalog function is pinned here, and a call with **any other** count is a `type` error, code `function_arity` (§17.2) — distinct from `function_domain`, which is a wrong **value** at the right count. The single-argument functions — `count`, `count_distinct`, `sum`, `avg`, `min`, `max`, `any_true`, `all_true`, `collect`, `year`, `month`, `day`, `date_of`, `age`, `lower`, `upper`, `length`, `round`, `abs`, `resolve` — take **exactly 1**; `duration_between` and `degree` take **exactly 2** (`degree`'s `dir` is mandatory — there is no one-argument `degree`); `substring` and `exists_path` take **exactly 3**; `concat` takes **2 or more**. So `count(a, b)`, `degree(node)`, `date_of()`, and `exists_path(a, b)` are each `type.function_arity`. The lone count-shaped value rule that stays `function_domain` is `concat` with fewer than two arguments (its one defined count-domain case, §7.4.3).

Every function is **pure and side-effect-free**: it performs no I/O, no clock read (temporal functions measure against the pinned instant `E`, §6.6), and no mutation. A function name is decided from a single token of `(`-lookahead (§5.4): a bare closed name immediately followed by `(` is a function call; in every other operand position there are no bare symbols (a symbol *value* is `sym(…)`), and a closed function name after a `.` is an ordinary field/map-key segment, never a call (§5.4). `now` and `today` are reserved barewords, **never** functions: `now()` and `today()` are a `syntax` error (§5.6).

Function and aggregate semantics are **total**: every well-formed call has exactly one defined result — including the empty-input case, the out-of-range case, the mixed-type case, and the `none`-argument case (§7.5) — or exactly one named error (§17). The following four subsections pin every result and rejection. Where a result is "a defined error," the precise code is §17.

**7.4.1 Numeric and rounding model.** `int` and `dec` are distinct CLC types (§3.0): `int(1)` is **not** `equals` `dec(1.0)`. The ordered comparators across an `int`/`dec` mix are the exact arbitrary-precision numeric comparison — the **sole** cross-type numeric comparison (§16.2); no other category mixes. `round(x)` rounds half-to-even (banker's rounding) to the nearest integer and returns `int`; `abs(x)` preserves the input type (`int`→`int`, `dec`→`dec`). For `min`/`max`/`sum` over a mix of `int` and `dec` inputs the common type is `dec` (any `dec` input promotes the result to `dec`); `sum` over all-`int` inputs returns `int`; `avg` always returns `dec`. There is no IEEE-754 floating point at any stage (§3.0).

**7.4.2 Aggregate semantics (the empty-input case is total).** An aggregate operates over a binding group (§8.5): the rows of a `group by` partition, or the whole result set when there is no `group by` (one group). Aggregates **skip `none` inputs** (a `none`-valued path contributes no element). This `none`-skipping applies to aggregate **inputs**, not to `group by` **keys**: a group-by key that resolves to `none` forms a single distinct `none` partition and is never dropped (§8.5). For a group of `m` non-`none` inputs:

| Aggregate | `m ≥ 1` result | Empty case (`m = 0`) |
|---|---|---|
| `count(x)` | `int` count of bound rows (counts rows, not values; `none` rows still count for `count` of the *binding variable*, see note) | `int(0)` |
| `count_distinct(x)` | `int` count of distinct values of `x` under canonical equality (NFC for strings, §7.4.5) | `int(0)` |
| `sum(x)` | numeric sum (`int` if all inputs `int`, else `dec`) | `int(0)` |
| `avg(x)` | `dec` arithmetic mean: the exact `dec` quotient `sum/m` when it terminates, else rounded **half-to-even to 34 significant decimal digits** (the CQL computed-`dec` precision, §23.3), yielding a finite canonical `dec` | `none` |
| `min(x)` | minimum under the ordered comparison; all non-`none` inputs MUST share one ordered aggregation domain — `{int,dec}`, `date`, `ts`, or `dur` (a `{date,ts}` mix is **not** a shared domain; `int`/`dec` mix returns the common type `dec`, a pure-`date` group returns `date`, a pure-`ts` group returns `ts`) | `none` |
| `max(x)` | maximum under the ordered comparison; all non-`none` inputs MUST share one ordered aggregation domain — `{int,dec}`, `date`, `ts`, or `dur` (a `{date,ts}` mix is **not** a shared domain; `int`/`dec` mix returns the common type `dec`, a pure-`date` group returns `date`, a pure-`ts` group returns `ts`) | `none` |
| `any_true(b)` | `bool(true)` iff at least one input is `bool(true)` | `bool(false)` |
| `all_true(b)` | `bool(true)` iff every input is `bool(true)` | `bool(true)` (vacuous truth) |
| `collect(x)` | a `list` of the inputs in the §16.2 collect order (ascending total order over each element's canonical serialization; duplicates preserved) | `[]` (the empty list) |

Note on `count`: `count(v)` over a binding variable `v` counts the rows bound to `v` in the group (it is the cardinality of the group, never `none`); `count(p)` over a path `p` counts the rows whose `p` is non-`none`. `avg` over a non-terminating quotient is worked: `avg` of `[ int(1), int(0), int(0) ]` is `int(1)/int(3)`, rounded half-to-even to 34 **significant** decimal digits (§23.3) — the single finite canonical `dec(0.3333333333333333333333333333333333)` (for `1/3`, which has no integer part, the 34 significant digits **equal** 34 fraction digits — 34 threes). For a quotient **with** an integer part the two readings diverge, and the rule is significant-digit, not scale-34: `avg` of `[ int(10), int(0), int(0) ]` is `int(10)/int(3) = dec(3.333333333333333333333333333333333)` with **33** fraction threes (the leading `3` before the point consumes one of the 34 significant digits). `sum(x)` and `avg(x)` over a non-numeric input are a `type` error (code `function_type`). **`min(x)` / `max(x)` require all non-`none` inputs to share one ordered aggregation domain** — `{int,dec}`, `date`, `ts`, or `dur`. For **aggregation**, `date` and `ts` are **separate** ordered domains (not a shared `{date,ts}` domain): a group mixing `date` and `ts` inputs is a `type` error (code `function_type`), because the result type would otherwise be ambiguous (a min over `[ date(2025-01-01), ts(2025-01-01T05:00:00Z) ]` could yield either a `date` or a `ts`, which project to distinct canonical bytes and so are seal-distinct, §16.1). With the mix forbidden there is **no** ambiguity: a pure-`date` group returns a `date`, a pure-`ts` group returns a `ts`, and an `int`/`dec` mix returns the common type `dec`. (This is narrower than the §7.2 *comparator* domain, where `date`↔`ts` cross-compare by widening, §6.5 — aggregation does **not** widen.) A non-ordered input type (a `string`, `sym`, `bool`, or `reference`) or any cross-domain mix (e.g. an `int` together with a `date`, or a `date` together with a `ts`) is a `type` error (code `function_type`), consistent with `sum`/`avg`; **strings are not ordered** (§7.4.5), so `min`/`max` over a string group is a `function_type` error, never a code-point fallback (a string ordering is reached only via `order by` and the §15 tie-break). An empty-group result of every aggregate is a positive conformance example (§19).

**7.4.3 Scalar functions.** Each is total over its domain; a `none` argument to any scalar function except the three none-handling graph functions (`resolve` / `exists_path` / `degree`, each with a defined per-function `none` behavior, §7.5) is a `type` error (code `function_type`):

| Function | Signature | Result | Edge cases |
|---|---|---|---|
| `year(t)` / `month(t)` / `day(t)` | `date`/`ts` → `int` | the UTC calendar component | argument not `date`/`ts` → `function_type` |
| `date_of(t)` | `ts` → `date` | the UTC date of `t` (time dropped) | argument not `ts` → `function_type` |
| `age(t)` | `date`/`ts` → `int` | the count of **completed `(month, day)` anniversaries** of `t`'s UTC date at or before `E`'s UTC date (§6.6), **signed**: a future `t` yields a **negative** `age`; a `t` equal to `E`'s date yields `int(0)`. Anniversary rule pinned in §23.2 (Feb-29 anchor completes on Mar-1 in a non-leap year). | argument not `date`/`ts` → `function_type` |
| `duration_between(a, b)` | (`date`/`ts`, `date`/`ts`) → `dur` | the **signed pure-seconds** duration from `a` to `b` — the exact UTC-instant difference projected to the canonical `dur(PTnS)` form (a `date` operand taken at `T00:00:00Z`), negative if `b` is before `a` (§23.2) | either argument not `date`/`ts` → `function_type` |
| `lower(s)` / `upper(s)` | `string` → `string` | locale-**independent** full Unicode default case mapping (Turkish/Azeri tailoring forbidden), output re-NFC (§7.4.5) | argument not `string` → `function_type` |
| `length(x)` | `string`/`list` → `int` | code-point count of a string (NFC scalar values) or element count of a list | argument not `string`/`list` → `function_type` |
| `concat(a, b, …)` | (`string`, `string`, …) ≥ 2 → `string` | concatenation, output re-NFC; **no coercion** (every argument MUST be a `string`) | fewer than 2 arguments → `function_domain`; any argument not `string` → `function_type` |
| `substring(s, start, len)` | (`string`, `int`, `int`) → `string` | the code-point substring of `s` of length `len` beginning at 1-based code-point position `start` (NFC code points) | `start < int(1)` or `len < int(0)` → `function_domain`; a range that runs past the end of `s` is clamped to the end (a shorter, possibly empty, string — **not** an error); argument types wrong → `function_type` |
| `round(x)` | `int`/`dec` → `int` | half-to-even rounding (§7.4.1) | argument not numeric → `function_type` |
| `abs(x)` | `int`/`dec` → same type | magnitude, type preserved (§7.4.1) | argument not numeric → `function_type` |
| `resolve(ref)` | `reference` → record \| `none` | the in-base record the reference resolves to, as a navigable value (§7.6) | see §7.6 (none-tolerant; no I/O) |
| `exists_path(a, b, t)` | (node, node, `string`) → `bool` | transitive reachability (§7.6) | see §7.6 (none-tolerant) |
| `degree(node, dir)` | (node, `direction`) → `int` | bounded relation count (§7.6) | see §7.6 |

`substring`'s out-of-range behavior is the one **clamping** case (a range past the end yields a shorter or empty string), chosen so list/string slicing is total; the boundary errors (`start < int(1)`, negative `len`) remain `function_domain` rejections so a malformed call never silently succeeds.

**The `direction` operand of `degree`.** The `dir` argument of `degree` is a value of the closed `direction` operand category — the reserved barewords `outgoing | incoming | either` (§7.1, §20.2), hoisted to an `operand` alternative precisely so the generic `function-call` production parses `degree`'s second argument; there is **no** dedicated enum-slot production for it. The three direction words are FIRST-disjoint from every other operand alternative, so `degree(@entity:freddy, outgoing)` and `degree(f, outgoing)` parse cleanly. A non-direction value in `degree`'s `dir` slot — `degree(f, sym(forward))`, `degree(f, "outgoing")`, `degree(f, int(1))` — **parses** (it is a well-formed `operand`) and is rejected after parse as a static **`type.function_type`** error (the closed `direction` category is the required argument type, and any other operand category is a type mismatch), not a "syntax error at an enum slot." Symmetrically, a `direction` operand appearing anywhere **other** than `degree`'s `dir` slot is also `type.function_type`. This one named §17 code classifies every bad `degree` direction; no parse-rejection path exists for it.

**7.4.4 Aggregate placement.** An aggregate (`count` … `collect`) **MAY** appear only in a `return` item or a `having` body (§8.5); an aggregate elsewhere is a `binding` error (code `aggregate_misplaced`, §17). A non-aggregated path in a `return` over a `group by` **MUST** appear in the `group by` list (§8.5), else a `binding` error.

**7.4.5 Strings are NFC code-point sequences.** Every string operation — `equals`, `in`, `not_in`, `contains`, `not_contains`, `starts_with`, `ends_with`, `matches`, `length`, `substring`, `lower`, `upper`, `concat`, and the `count_distinct` / `group by` / list-`contains` equality — is evaluated over **NFC** scalar-value sequences at the CLC-frozen Unicode version (§3.0, CNL §13.4), **case-sensitive**, with **no** locale or collation. A precomposed and a decomposed spelling of the same text are equal (both normalize to NFC). The ordered comparators (`greater_than`/`at_least`/`less_than`/`at_most`) do **not** apply to strings (a string operand is a `type` error); a string sort order is reached only via `order by` and the §15 tie-break, which is ascending code-point order over the NFC scalar values (§15). `lower`/`upper` never apply locale tailoring, so `lower("İ")` is the locale-independent default mapping, never the Turkish dotless-i; the only case-folding path in CQL is the explicit `lower`/`upper` (the `matches` regex forbids `(?i)`, §18.3).

### 7.5 The none-operand rule

A path that navigates into a missing optional field yields `none` (§6.2, §7.1) — that is never an error. But passing `none` **as an operand or argument** is governed by one closed rule:

- The unary comparators `exists` / `is_none` / `is_not_none` are the **defined** way to test for `none`: they accept any path, including one resolving to `none`, and return a `bool`.
- For **every other comparator** (the binary and list comparators of §7.2), a `none` operand on either side is a defined **`type` error** (code `none_operand`, §17), not a silently-`false` comparison. Use `is_none` / `is_not_none` to guard. (For example, `f.core.confidence at_least dec(0.7)` over a record whose `confidence` is `none` is a `none_operand` `type` error, not silently `false`; write `all f.core.confidence is_not_none f.core.confidence at_least dec(0.7) end all` to admit only present-and-high-confidence records.) **A `none`-valued aggregate result is an ordinary `none` operand under this rule.** The `none` that `avg` / `min` / `max` returns over an empty or all-`none` group (§7.4.2) is not a special carve-out: a `having avg(p.core.confidence) at_least dec(0.5)` over a group whose `avg` is `none` passes that `none` to the binary comparator `at_least` and is therefore a `type.none_operand` error — **not** a silently-dropped partition (§7.5 forbids the silent-`false` reading, and §8.5 does not filter it). Guard it the same way, with the aggregate repeated under the unary test: `having all avg(p.core.confidence) is_not_none avg(p.core.confidence) at_least dec(0.5) end all`. (Contrast `order by`: a `none`-resolving aggregate in an `order by` key is **not** an operand and never errors — it sorts in one defined position per §15.2, never raising `none_operand`.)
- **A `none` list *element* is distinct from a `none` operand.** List membership (`in` / `not_in` / list-`contains` / `not_contains`) is canonical-JSON **element** equality over the §16.2 substrate (where `none` is the JSON `null` value), **not** the `equals` comparator. A `none` **element** of the right-hand list is a comparable value: it raises **no** `none_operand` error, never matches a non-`none` operand, and matches **only** a `none`-valued operand. A `none` **operand** itself — `x in none`, `contains none`, or a `none` left operand — is `none_operand` (a `none` left operand is named first by the §17.1 precedence within type). Conformance: `sym(a) in [ sym(a), none ]` → `bool(true)`; `sym(z) in [ sym(a), none ]` → `bool(false)`.
- For **scalar / string / temporal / numeric functions** (§7.4.3, every function *except* the three graph functions), a `none` argument is a **`type` error** (code `function_type`). Use `exists` / `is_none` to guard.
- The **three graph functions** — `resolve`, `exists_path`, `degree` — are the **only** functions with a defined, **per-function** `none`/unresolved behavior (rather than the blanket scalar `function_type` rule). This is a deliberate, **enumerated, closed** exception, and the per-function behavior is stated explicitly (not a uniform "returns a value"): `resolve(none)` → `none`; `exists_path` with a `none`/unresolved `a` or `b` → `bool(false)`; `degree(none, <dir>)` / `degree(<unresolved>, <dir>)` → `type.function_type` (a missing node is **not** a degree-zero node, §7.6). `degree`'s `dir` is mandatory — a one-argument `degree(node)` is `type.function_arity` (§7.4), not a `none` case. So two of the three (`resolve`, `exists_path`) **absorb** `none` into a defined value, and one (`degree`) **errors** on `none` by the missing-node convention; all three are listed here because each has a *defined, enumerated* `none` outcome, not because each returns a value.

`none` therefore has exactly one role in an operand position — it is the value an absent field resolves to and the value `resolve` / `exists_path` absorb (while `degree` rejects it) — and is never an overloaded sentinel that silently passes or fails a comparison.

### 7.6 Graph-function evaluation model and bounds

The three graph functions are **total**, **deterministic**, and **bounded** over the in-scope base set (§6.1, §8.2); each terminates by construction (finite graph plus a visited-set), and each has a defined `none`/unresolved behavior (§7.5). They are routed through the **generic** `function-call` production (§7.4) with arity enforced by the comparator/function arity rules (§17) — there are **no** dedicated grammar productions for them, so no reduce/reduce conflict with the generic call is introduced.

**The `node` operand category.** The `node` argument of `exists_path` and `degree` is not a fourth `operand` alternative; it is the subset of the §7.1 `operand` grammar that **denotes an in-base record**: a `reference` (a bare `@ns:id`), a `resolve(…)` result, or a **bound record variable** (`bound-var`, a bare binding variable used as a whole-record operand, §7.1). Any **other** operand category in the `node` position (a `literal`, a `path` that resolves to a non-reference scalar, an `instant-word`, a `parameter` not bound to a reference, etc.) is a `type` error (code `function_type`), paralleling `resolve(<non-reference>)`. Worked positive forms: `degree(@entity:freddy, outgoing)` (a `reference` node), `degree(f, outgoing)` (a `bound-var` node), and `exists_path(@entity:a, @entity:b, "depends_on")` (two `reference` nodes). A `none`/unresolved node is handled per each function's defined behavior below — it is **not** a separate grammar case.

- **`resolve(ref)`** returns the in-base record that `ref` resolves to, as a navigable value (so `resolve(@plan:x).core.content.goal` reads through it). It **never** performs I/O. Defined edge cases: `resolve(<non-reference>)` is a `type` error (code `function_type`); `resolve(none)` is `none`; `resolve` of a **dangling** Canon-kind reference (no target in scope) is `none`; `resolve(@external:…)` (and any origin-namespace reference, §6.1) is `none` and never dereferences a URI (§18.5).
- **`exists_path(a, b, t)`** is **transitive multi-hop reachability**: it is `bool(true)` iff there is a path of length ≥ 1 from node `a` to node `b` following only `relation` edges whose `core.content.type` equals the symbol named by the string `t`. It is evaluated as a bounded breadth-first search with a visited-set, terminating by construction. **Undirected edges (keyed off `directed`, mirroring §8.3).** A `relation` whose `core.content.directed` is `bool(true)` is traversable only `from`→`to`; a `relation` whose `directed` is `bool(false)` is traversable in **both** directions (`from`→`to` and `to`→`from`), exactly as `follow … either` treats it symmetric (§8.3). There is **no** reflexivity: `exists_path(a, a, t)` is `bool(true)` only via an actual length-≥1 cycle, never trivially — and an undirected single edge `a—b` does **not** make `exists_path(a, a, t)` true (a single edge is not a length-≥1 cycle). Defined edge cases: `a` or `b` `none`/unresolved → `bool(false)`; the third argument not a `string` → `function_type`; the per-call path-length bound (64) or node bound (10000) exceeded → `limit_exceeded.exists_path` (§17.3).
- **`degree(node, dir)`** returns the `int` count of `relation` edges incident to `node` in the direction `dir`, where `dir` is the closed `direction` operand `outgoing` / `incoming` / `either` (§7.4.3, §7.1; a non-direction value is a static `type.function_type`, not a syntax error). `dir` is **mandatory** — `degree` takes exactly two arguments, and a one-argument `degree(node)` is a `type` error (code `function_arity`, §7.4), not a defaulted direction. **Undirected edges (keyed off `directed`, mirroring §8.3).** A `relation` whose `core.content.directed` is `bool(true)` contributes to `outgoing` at its `from` node and to `incoming` at its `to` node. A `relation` whose `directed` is `bool(false)` contributes to **both** `outgoing` and `incoming` at **each** of its two endpoints. Under `dir = either`, each incident edge is counted **exactly once** — the de-duplicated incident-edge set — so a single undirected edge between `node` and another node adds **1** to `degree(node, either)`, never 2. A self-loop (`from` equal to `to`, if permitted) is one incident edge: it counts once under `either`, and a directed self-loop adds 1 to both `outgoing` and `incoming` at the single node. Defined edge cases: `degree(none, <dir>)` or `degree(<unresolved>, <dir>)` is a **`type` error** (code `function_type`) — it is **not** a silent `int(0)` (a missing node is not a degree-zero node; this convention is stated explicitly and unifies with the §7.5 none-operand rule); the per-call edge bound (10000) exceeded → `limit_exceeded.degree` (§17.3).

**Shared, order-independent budget.** The total-nodes-visited budget (100000, §17.3) is computed over the **de-duplicated** set `V` of nodes visited across **all** `follow` steps and **all** `resolve` / `exists_path` / `degree` calls of one statement, for the fixed `(statement, base set, parameter map, E)` tuple — it is a **set** size, not a per-visit running counter — so exhaustion is independent of evaluation order. Exceeding it is `limit_exceeded.nodes_visited` (§17.3). (§18.3 is the security narrative for these bounds; the authoritative code catalog is §17.3.) In a sandboxed evaluator (a CNL `check:` or a `validate check rule`, §18.2) the same budget applies with ceilings no larger than the host's.

## 8. Statement: `read`

`read` is the sole retrieval statement. It names its source base(s), binds variables, optionally traverses the relation graph, filters, selects a governance view and a bi-temporal position, aggregates, orders, pages, and returns a shaped result. `read` is the only statement available at the `read_only` conformance level (§2.1) and is side-effect-free. Every clause appears in **one** fixed canonical order (§8.1); the boolean sublanguage of `filter` / `having` is the single labeled-end group surface of §7.3; every literal is a self-typing CLC constructor and every path is fully-qualified (§3.0, §6.2).

### 8.1 The fixed canonical clause order

The clauses of a `read` **MUST** appear in exactly this order (§20.4). There is **one** order and no permutation: a clause out of order, or a clause appearing twice, is a `syntax.unexpected_token` error (§17.2). This fixed order is **not** a meaning-bearing ordering — every clause is named and the AST normalizes to one canonical form (§16.1), so the order carries no semantics; it exists solely to give the single surface one spelling a model never has to choose among.

```
read
  from @base:<id> { , @base:<id> }        # REQUIRED (module form); ≥1 base (§4.5, §8.2)
  match <kind-selector> as <var>          # 0..*  binding clause(s) (§8.2)
  start with <ref-list> as <var>          # 0..1  traversal seed(s) (§8.3)
  follow relation "<type>" <dir> [as <edge>] to <var>   # 0..*  traversal step(s) (§8.3)
  filter … end filter                     # 0..1  (§8.4, §7.3)
  view <view>                             # 0..1  (normalizes to view effective, §6.4)
  valid_at <instant>                      # 0..1  valid-time travel (§6.5)
  recorded_at <instant>                   # 0..1  transaction-time travel (§6.5)
  group by <path-list>                    # 0..1  (§8.5)
  having … end having                     # 0..1  (REQUIRES group by — else binding.having_without_group_by; §8.5)
  order by <order-key> { , <order-key> }  # 0..1  (§8.5)
  limit <count>                           # 0..1  (§8.5)
  offset <count>                          # 0..1  (§8.5)
  return … end return                     # 0..1  (normalizes to return as canon, §8.6)
end read
```

**Binding multiplicity (a static rule).** A `read` **MUST** introduce at least one binding: at least one `match` clause **or** the single `start with` clause. A `read` with neither is a `binding.empty_read_binding` error (§17.2). The grammar admits the binding clauses as bracketed-optional; this static rule resolves them required-xor-forbidden, so optionality is purely surface and carries no inferred meaning (§20.11).

`<kind-selector>` is a single kind symbol-token, a comma-list of kind symbol-tokens, or the bareword `any` (§20.4). `<dir>` is `outgoing`, `incoming`, or `either` (§8.3). `<instant>` is a `date(…)` / `ts(…)` literal, the bareword `now` / `today`, or a `$param` (§6.5). `<count>` is an `int(…)` literal or a `$param` (§8.5). `<order-key>` is `<path-or-function-call> ( ascending | descending )` (§8.5).

**Materialized surface defaults.** Three clauses are surface-optional but **normalize to an explicit resolved value** in the canonical AST, so an omitted clause and its explicit form are byte-identical ASTs and omission carries **no** inferred meaning:

- an omitted `view` normalizes to explicit `view effective` (§6.4);
- an omitted `valid_at` / `recorded_at` normalizes to the instant resolved relative to `E` (§6.5);
- an omitted `return` normalizes to the `as canon` shape over the primary binding (§8.6).

### 8.2 Binding: `from` and `match`

`from @base:<id>` names the source base(s) of the read (REQUIRED in module form, §4.5). It **MAY** list several bases for a **federated** read: `from @base:freddy-memory, @base:freddy-archive`. Cross-base references (`@base::ns:id`, §3.0) resolve across the named set; a cross-base reference to a base not in the named set is a `reference.unloaded_base` error (§17.2). A federated read is side-effect-free and is unconstrained by the single-write-base rule (§4.5.1).

`match <kind-selector> as <var>` binds `<var>` to **every** record of the selected kind(s) within the active governance view (§6.4). `match any as f` binds records of every kind.

```
read
  from @base:freddy-memory
  match fact as f
end read
```

To bind a specific record, match its kind and filter on `f.id`, or navigate it directly as a path root (`@fact:x.core.content.object_ref`, §7.1). **Multiple** `match` clauses introduce multiple variables — a cross-product constrained by the `filter`, i.e. a join expressed through conditions, never through positional join syntax:

```
read
  from @base:freddy-memory
  match fact as a
  match fact as b
  filter
    a.core.content.subject_ref equals b.core.content.subject_ref
    a.core.content.predicate equals sym(born_in)
    b.core.content.predicate equals sym(resides_in)
  end filter
end read
```

Here the three filter siblings are AND-combined (§7.5); the join is the first condition relating `a` and `b`, stated explicitly as a comparison.

### 8.3 Traversal: `start with` … `follow relation`

Graph traversal seeds explicit nodes with `start with` and walks `relation` records with `follow relation` (§6.1). Traversal is **bounded** by the processor limits of §17.3 (a `follow` chain length ceiling and a shared per-statement node budget); exceeding the chain-length ceiling is `limit_exceeded.follow_depth` and exhausting the shared node budget is `limit_exceeded.nodes_visited` (§17.3), never a silent truncation.

```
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

`start with <ref-list> as <var>` seeds `<var>` with the listed references (and `$param` seeds, §5.3). There is at most one `start with` clause (§8.1).

Semantics of `follow relation "<type>" <dir> [as <edge>] to <target>`:

- `outgoing` binds `<target>` to the resolved `core.content.to` of every `relation` record whose `core.content.type` equals the symbol named by `"<type>"` and whose `core.content.from` references the source node.
- `incoming` binds `<target>` to the resolved `core.content.from` of every such relation whose `core.content.to` references the source node.
- `either` is the union of both; a relation with `core.content.directed` equal to `bool(false)` is treated as symmetric regardless of which endpoint matched (CNL §9.2).
- The **source** of a step is the variable bound by the immediately preceding `start with` or `follow … to`. The optional `as <edge>` binds the `relation` record itself, so its own fields are filterable (`e.core.content.confidence`, for example).
- Steps **chain**: each `follow` traverses from the previous step's `to` variable; a path of hops is exactly a sequence of `follow` steps (there is no repeated-`to` shorthand). A `follow` step whose source variable is not bound by a preceding `start with` or `follow` is a `binding.unbound_variable` error (§17.2).

### 8.4 Filtering, view, and bi-temporal position

`filter … end filter` carries a `condition-seq` in the single labeled-end boolean surface of §7.3. Direct sibling conditions are AND-combined (the one implicit boolean rule, §7.5); any other composition is an explicit `all` / `any` / `not` group. `view` selects the governance subset (default `effective`, §6.4); `valid_at` and `recorded_at` pin the bi-temporal position (§6.5).

```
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

The three `filter` siblings are AND-combined; the `any` group is OR. `view effective` is in scope before filtering. `valid_at date(2025-01-01)` keeps records whose claim was true in the world at that date (§6.5). A `filter` condition that compares against a possibly-`none` path **MUST** guard it with `is_not_none` first, since a `none` operand to a binary comparator is a `type.none_operand` error, not a silent `false` (§7.5).

### 8.5 Aggregation, grouping, ordering, and paging

- `group by <path-list>` partitions the bindings by the listed fully-qualified paths. Under a `group by`, a `return` item **MAY** be an aggregate function (§7.4), and every **non-aggregated** returned path **MUST** appear in the `group by` list — a non-aggregated return path absent from `group by` is a `binding.group_by_missing` error (§17.2). A group-by key path that resolves to `none` (an ABSENT optional field, §6.2) forms a **single distinct `none` partition**: group keys are compared under §16.2 canonical-JSON equality, where `none` is the JSON `null` value (CNL §13.4 rule 6 — a value, not a missing comparand), so all `none`-keyed rows collapse into one `none` group and a `none`-keyed row is **never** dropped (the §7.4.2 `none`-skipping applies to aggregate inputs, not to group keys). A multi-key `group by` partitions by the **tuple** of resolved key values, with `none` admitted in any position.
- Without `group by`, an aggregate in `return` aggregates over the **entire** result set as a single group, yielding one row (§7.4.2). The empty-input case of every aggregate is total (§7.4.2): `count` of an empty group is `int(0)`, `avg`/`min`/`max` of an empty group is `none`.
- `having … end having` is a `filter`-shaped block (the same §7.3 surface) evaluated **after** aggregation; it **MAY** reference aggregates and it **REQUIRES** a preceding `group by`. A `having` with no preceding `group by` in the same `read` is a **`binding.having_without_group_by`** error (§17.2): the §20.4 grammar lists `[ groupby-clause ]` and `[ having-clause ]` as **independent** bracketed-optionals in canonical order, so a `having` with no `group by` **parses** — the violation is a static co-occurrence rule decided after parse, exactly like `binding.empty_read_binding`, **not** a `syntax.unexpected_token` (whose out-of-position / out-of-order / duplicated-token trigger is not met here). A **`none`-valued aggregate result** referenced in a `having` comparison is an **ordinary `none` operand** under §7.5: a `having avg(p.core.confidence) at_least dec(0.5)` over a group whose `avg` is `none` (an empty or all-`none` group, §7.4.2) is a `type.none_operand` error — **not** a silently-dropped partition. Guard it with the aggregate repeated under the unary test: `having all avg(p.core.confidence) is_not_none avg(p.core.confidence) at_least dec(0.5) end all`. (In an `order by` key a `none` aggregate is **not** an operand and never errors — it sorts per §15.2.) An aggregate used outside a `return` item or a `having` body is a `binding.aggregate_misplaced` error (§17.2).
- `order by <order-key> { , <order-key> }` sorts by one or more keys; each key is `<path-or-function-call> ( ascending | descending )` with the **direction written explicitly per key** — there is no default direction. String keys sort by ascending NFC code-point order (§7.4.5, §15); a non-total `order by` is tie-broken by the §4.7 total order, so the result is byte-deterministic. A `none`-resolving `order by` key (a missing optional field, or a `none` aggregate over an empty or all-`none` group, §7.4.2) is **never** an error — unlike a comparator operand, an `order by` key is not subject to the §7.5 `none`-operand rule — and sorts in **one** defined position: **after** every present value under `ascending` and **before** every present value under `descending` (`none` is the maximal/last position), with ties among `none` keys falling through to the next authored key and then to the §15.2 lexicographic tie-break (§15.2 rule 1).
- `limit <count>` and `offset <count>` page the ordered result; `<count>` is an `int(…)` literal or a `$param` bound to an `int`. A result exceeding the configured row ceiling is a `limit_exceeded.result_rows` diagnostic (§17.3), never a silent truncation.

```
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

Here the result is grouped by polarity; the non-aggregated returned path `p.core.content.polarity` appears in the `group by`, and `count(p)` is the per-group row count (§7.4.2). The result is ordered by that count descending, with ties broken by the §4.7 total order. A preference whose `polarity` is ABSENT contributes to a single `none`-keyed row (the `none` partition), not dropped — `polarity` is an optional field, and a `none` group key forms one distinct partition (§7.4.2).

### 8.6 The `return` block and result shapes

`return` projects the result. A `return` block is **either** an item list **or** a single shape clause — never both. The two alternatives are FIRST-disjoint in the grammar (a shape begins with `as`, an item begins with an operand, §20.4), so supplying both does not parse and is a `syntax.return_shape_with_items` error (§17.2).

**Item-list form (a table, §15).** Each item is `<operand> as <alias>`. The `as <alias>` is **REQUIRED** on every item; the alias is the result column key and **MUST** be unique within the `return` block. A duplicate alias within one block is a `binding.duplicate_alias` error (§17.2); an alias that is a reserved word is a `binding.reserved_word_identifier` error (§5.4). There is **no** alias-defaulting from the last path segment — the alias is always written.

```
return
  f.id as id
  f.core.content.subject_ref as subject
  f.core.content.object_ref as city
  f.core.confidence as confidence
end return
```

The `distinct` modifier (`return distinct`) de-duplicates the resulting rows under canonical-JSON row equality (§16.2). It is meaningful only for the item-list (table) form, where it is recorded as the table node's `distinct` flag in the AST (§16.1); the lossless shape forms below emit whole records and carry no `distinct` flag.

**Shape form (a lossless record emission).** A `return as <shape>` clause emits the matched **primary records** — the records bound by the first `match` or by `start with` — in the named lossless form, and takes **no** item list:

| Shape clause | Result |
|---|---|
| `return as canon` | The matched primary records as a `.canon` fragment — lossless and re-importable (§16.3; CNL §13.5). |
| `return as json` | The matched primary records as CNL canonical JSON (JSON-C14N, CNL §13.4) — lossless. |
| `return as yaml` | The matched primary records as the pinned CNL YAML projection (CNL §14) — lossless. |

When `return` is **omitted** entirely, it normalizes to `return as canon` over the primary binding (§8.1) — so a bare `read … end read` is a lossless extraction of the matched records, with the omitted and explicit surfaces sharing one canonical AST (§16.1).

```
# Lossless export of Freddy's effective facts as a portable .canon fragment.
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
  end filter
  return as canon
end read
```

A `table` result is an ordered list of rows keyed by the return aliases; a `canon` / `json` / `yaml` result is a lossless emission of the matched primary records (§15, §16.3). Either way the result is byte-deterministic under the §4.7 total order for a fixed `(canonical text, base snapshot, parameter map, E, configured limits)`.

## 9. Statement: `assert`

`assert` is the **governed insertion** primitive: it appends **one** new immutable Canon record to a base. It is the first of the **six** governed-mutation statements (`assert`, `supersede`, `transition`, `reject`, `retract`, `derive`); the read-only `validate` (§14) is the seventh governed statement but mutates nothing. `assert` is the simplest — it writes a single record's substance and entry-state and nothing else. `assert` is a **mutating** statement, available only to a processor at conformance level `mutating` or `reasoning` (§2.1); a `read_only` processor, or a sandboxed evaluator (a CNL Composition `check:` or a `validate check rule`, §18.2), rejects it with `capability.unsupported_statement` (§17).

An `assert` body is a CNL `core` object (§9.1) — the same `core` a model already writes in CNL, consumed from the CLC (§3.0) — preceded by a mandatory `status:` line that names the record's governance entry state, and closed by a mandatory `into @base:<id>` clause that names the single write base. There is no surface-level sugar, no defaulted field, and no elided clause: `status:` and `into` are **always written**, every scalar is a self-typing constructor (§3.0), and every path is fully-qualified (§6.2).

### 9.1 Surface and the canonical example

The grammar is §20.5:

```ebnf
assert        = "assert" , ws , reference , nl ,
                status-member ,
                core-member , { core-member } ,
                into-clause ,
                end-stmt("assert") ;
status-member = "status" , ":" , ws , lifecycle-state , nl ;
into-clause   = "into" , ws , reference , nl ;
```

`core-member` is a CLC `core` member — a `field: value` line or a labeled `<block> … end <block>` block — consumed from CNL §20 by reference (§3.0); CQL does **not** re-specify the core grammar. A worked `assert`:

```
assert @fact:fav-color
  status: proposed
  kind: sym(fact)
  assertion: "Freddy's favorite color is teal."
  confidence: dec(0.9)
  content
    object_text: "teal"
    predicate: sym(favorite_color)
    subject_ref: @entity:freddy
  end content
  into @base:freddy-memory
end assert
```

Every non-string scalar is a constructor (`dec(0.9)`, `sym(favorite_color)`); the subject is a reference (`@entity:freddy`); the controlled predicate token is `sym(favorite_color)`, never a bare word; the free-text object is a double-quoted string in the split key `object_text` (CNL §9.3); the entry state is the explicit `status: proposed`; the write base is the explicit `into @base:freddy-memory`. The statement is closed by the labeled `end assert` (§5.5).

The order of clauses is fixed by the grammar: the `@fact:…` id on the opener line, then the `status:` line, then one-or-more `core-member` lines, then the `into` clause, then the closer. The **interior** order of the `core` members themselves is the CLC's canonical ascending NFC code-point member order (CNL §13.5, rule CM): in `core`, `assertion` < `confidence` < `content` < `kind` < `provenance` < `salience` < `temporal`; in `content`, `object_*` < `predicate` < `subject_*`. The author writes the members in canonical order and the canonical printer (§16.4) re-emits them in that order; authored order is parser-inert (§5). The example above is shown in canonical member order.

### 9.2 The mandatory `status:` entry state

The `status: <lifecycle-state>` line is **required** on every `assert`: `state` is always required, there is no `meta.default_state` inference. Its value is drawn from the closed `lifecycle-state` alternation (§20.5):

```
submitted   waiting_room   proposed   canonical   rejected   retracted   superseded
```

A value outside this closed menu is a `syntax` error at the enum slot (`syntax.unexpected_token`, §17). The seven states are the CNL closed seven-state set (CNL §12.1); CQL invents none.

Two governance constraints apply to the entry state of a **new** record:

- A new record normally enters a **reviewing** state — `submitted`, `waiting_room`, or `proposed` — so it is governed before it becomes effective truth. Entering directly at the **accepted** state `canonical` is permitted by the grammar but is gated by the base's **curation gate** (the same gate that governs `derive`'s `produce`, §13.1). The curation gate governs **only** the single accepted state `canonical`; its verdict is **uniform across the two governed levels** and never floors: at a **governed** base **and** at a **strict** base, an author-supplied `status: canonical` on an `assert` is **rejected** with `governance.curation_gate` (§17) — a record must be **accepted** into `canonical` by an explicit `transition` (§11), never asserted straight into it; at a **core** base the author may assert `canonical` directly, because `core` does not run the curation gate. There is **no flooring and no silent rewrite** on any path: the executed record's `status.state` always equals the authored value, so the conformance level changes only **which inputs are rejected**, never the meaning of an accepted record (CNL §2.1 level-meaning-invariance) and `parse(print(A)) == A` is preserved. This matches the `produce` gate exactly (§13.7), which raises the same `governance.curation_gate` code for `canonical`.
- The two **terminal withdrawal** states `rejected` and `retracted`, and the **derived** state `superseded`, are **never** entry states for a *new* record, at **any** conformance level **including `core`** (this is a structural governance rule, not a level-dependent curation gate): a record is `rejected` only via `reject` (§11), `retracted` only via `retract` (§12), and `superseded` only via `supersede` (§10). Asserting a new record directly into `rejected` / `retracted` / `superseded` records a withdrawn-or-superseded claim with no withdrawal event and no predecessor — a structural impossibility — and is a `governance.illegal_entry_state` error (§17.2), fired at **any** conformance level including `core` (distinct from the level-dependent `curation_gate`, which governs only the accepted state `canonical`). The **same** code `governance.illegal_entry_state` covers the terminal/derived entry state identically across all three new-record statements — an `assert`, an inline `with new` successor (§10.3), and a `derive`'s `produce` (§13.7). A withdrawn claim is reached by asserting it into a reviewing state and then withdrawing it, so its lifecycle history is recorded, never fabricated at insertion.

`status:` carries no inferred value and no default: its omission is a grammar non-parse (the `status-member` is non-optional in §20.5, so a body without it does not parse), never a silent fallback to `canonical` or to a base default. There is exactly one way to state a new record's entry state, and it is always written.

### 9.3 The `core` body and engine-materialized fields

The body after `status:` is a CLC `core`: `kind:` (required; the id's namespace MUST equal `kind`, CNL §8.3), `assertion:` (the human-readable claim, a double-quoted string), the optional `content … end content` block (the kind-typed structured claim, CNL §9), `confidence:` / `salience:` (bounded `dec` scalars), the optional `temporal … end temporal` and `provenance … end provenance` blocks, and an optional `seal:`. These are validated under the CLC's own rules (CNL §8–§13) and are not restated here.

CNL is authoritative for the CLC temporal model. `core.temporal.recorded_at` is an OPTIONAL (`0..1`, omit-only) transaction-time-start field, **authored at creation and then immutable** as part of `core`, and **never** reconstructed, materialized, or fabricated by any tool (CNL §10, §13.2). A CQL engine is such an ingesting tool, so a CQL `assert` **does not fill `recorded_at`**: it is carried into the new record **only if the author supplies it**, and stays **ABSENT** ("not stated", CNL §4.4) when omitted. There is **no** `E`-default for `recorded_at` and **no** author-forbidden-field rejection for it — `recorded_at` is treated exactly as `valid_from` already is: authored or ABSENT, never silently defaulted (§6.6) and never fabricated by the engine. (Authored validity-time, `valid_from` / `valid_to`, is likewise the author's world-truth claim, CNL §10.) The transaction-time **end** of a record is **not** a `core` field: it is the mutable status-side `status.superseded_at`, set by the `supersede` operation on the predecessor alongside `status.superseded_by` (§10.4, CNL §10, §12.4).

One field is **engine-materialized** on an `assert`:

- `core.seal`, when the base seals records, is computed by the processor over the canonical JSON of `core` minus `seal` (CNL §13.1). An author MAY supply a `seal:` only where the CLC admits an author-supplied seal; a seal that does not match the recomputed digest is caught by `validate`'s `seals` check (§14).

`core.provenance.by` (the producer of substance) and `core.provenance.method` are ordinary authored `core` members on an `assert` (the producer is whoever made the claim); they are engine-materialized only on a `derive` (§13), where the method is fixed to `derived`. On an `assert`, `provenance.method` defaults to nothing and is authored explicitly where the base requires it (a strict base requires a `provenance` block with a `method`, CNL §11.1).

### 9.4 Identity and the duplicate rule

The opener names the new record's reference `@ns:id`. Its `id` MUST NOT already exist in the write base: an `assert` onto an id already present is a `duplicate.id_exists` error (§17) — *to change an existing claim, use `supersede` (§10), never a second `assert`*. This keeps a record's local-id a stable, never-reused identity: the immutable `core` of `@fact:fav-color` is written once, and every later evolution of that claim is a **new** record with a **new** id that supersedes it (CNL §6.4, §12). There is exactly one insertion path and exactly one replacement path, and they do not overlap.

The write base is the `into @base:<id>` target. Every mutation in a module MUST name the **same** write base (byte-identical canonical `@base:<id>`); two distinct `into` targets across a module's mutations is a `binding.multi_base_write` error reported before execution (§4.5). The asserted record is resident in that base; CQL/1.1 defines no cross-base or distributed write.

### 9.5 Asserting into a non-default reviewing state

A worked example asserting an extracted, not-yet-reviewed claim into `submitted` with an explicit provenance block:

```
assert @fact:rumor
  status: submitted
  kind: sym(fact)
  assertion: "A competitor may be raising a round."
  confidence: dec(0.3)
  provenance
    by: @agent:extractor
    method: sym(extracted)
    sources: [ @trace:s-991 ]
  end provenance
  into @base:freddy-memory
end assert
```

The entry state is the explicit `status: submitted`; the provenance `method` is the controlled token `sym(extracted)`; the producer key is `by` (CNL §11.2), valued by a producer-eligible reference `@agent:extractor` (the closed namespace set `{ @agent, @tool, @entity }`, CNL §11.2); `sources` is a list of origin-namespace references. Everything is constructor-typed; the statement is closed by `end assert`.

### 9.6 The `assert` AST

An `assert` maps to the §16.1 AST node:

```
{ "statement": "assert",
  "id": "@fact:x",
  "status_state": "submitted",
  "core": { … },
  "into": "@base:id" }
```

`status_state` is the required entry state; `into` is the required write base; `core` is the CLC-projected core object (constructor literals projected to their typed JSON, CNL §13.4 rule 4–8). An author-supplied `recorded_at` is an ordinary immutable `core` member carried into the AST verbatim. Only the engine-materialized `core.seal` is **not** part of the authored AST — it is filled at execution against the base's seal policy and so is reproducibility-relative, not statement-intrinsic (§16.1). The AST is serialized under the CLC JSON-C14N rules (§16.2); two `assert` statements that mean the same thing have byte-identical ASTs.

### 9.7 Negative examples (each a defined rejection, §17)

```
# binding.multi_base_write — two mutations targeting different bases in one module
assert @fact:a
  status: proposed
  kind: sym(fact)
  assertion: "…"
  into @base:one
end assert
assert @fact:b
  status: proposed
  kind: sym(fact)
  assertion: "…"
  into @base:two
end assert
```

```
# duplicate.id_exists — @fact:fav-color already present in the base (use supersede)
assert @fact:fav-color
  status: proposed
  kind: sym(fact)
  assertion: "…"
  into @base:freddy-memory
end assert
```

```
# governance.illegal_entry_state — new record asserted straight into a derived/terminal state (any level, incl. core)
assert @fact:x
  status: superseded
  kind: sym(fact)
  assertion: "…"
  into @base:freddy-memory
end assert
```

```
# governance.curation_gate — author-supplied status: canonical at a governed or strict base
# (a record reaches canonical only via an explicit transition, §11)
assert @fact:x
  status: canonical
  kind: sym(fact)
  assertion: "…"
  into @base:freddy-memory
end assert
```

```
# syntax.noncanonical_literal — bare decimal confidence (use dec(0.9))
assert @fact:x
  status: proposed
  kind: sym(fact)
  assertion: "…"
  confidence: 0.9
  into @base:freddy-memory
end assert
```

The first is reported once for the module (the offending pair of `into` targets); the rest are reported against the offending statement, each with its single §17 code. There is no free-text-only diagnostic and no silent acceptance.

---

## 10. Statement: `supersede`

`supersede` is CQL's **governed replacement** — the immutability-preserving "update." It never edits substance: it establishes a **successor** record and re-points governance from one or more **predecessor** records to that successor (CNL §12.2). The predecessors' immutable `core` is untouched; only their mutable `status` changes. `supersede` is a **mutating** statement (conformance level `mutating` or `reasoning`, §2.1); a `read_only` processor or a sandboxed evaluator rejects it with `capability.unsupported_statement` (§17).

There are exactly **two** surface forms, distinguished by whether the successor already exists or is created inline, and one statement may name **several** predecessors (an entity-merge or consolidation). Both forms require `by`, `at`, and `into`; both forbid self-supersession, duplicate predecessors, supersession of an already-superseded record, and supersession forks (§10.6). There is no third form and no relaxation.

### 10.1 Surface and the two forms

The grammar is §20.6:

```ebnf
supersede     = "supersede" , ws , reference , { "," , reference } , ws ,
                ( with-existing | with-new ) ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("supersede") ;
with-existing = "with" , ws , reference , nl ;
with-new      = "with" , ws , "new" , ws , reference , nl ,
                status-member , core-member , { core-member } ,
                end-stmt("with") ;
by-clause     = "by" , ws , reference , nl ;
at-clause     = "at" , ws , instant , nl ;
reason-clause = "reason" , ws , string , nl ;
```

The predecessor list is `reference , { "," , reference }` (one or more comma-separated `@ns:id` references, no trailing comma). The successor clause is **either** `with <successor-ref>` (an already-asserted record) **or** `with new <successor-ref> … end with` (an inline new record). The two are FIRST-disjoint at the second token after `with` (`new` versus a `@`-reference), so the alternation is single-token-decidable and the grammar loads conflict-free (§20.6, §20.11). `by` and `at` are required; `reason` is optional; `into` is required.

### 10.2 Supersede with an existing successor (`with`)

The successor record already exists in the base (asserted earlier in the module or in a prior module). `supersede` only re-points governance:

```
supersede @fact:dubai-residence with @fact:residence-marina
  by @agent:freddy
  at now
  reason "User moved to Dubai Marina."
  into @base:freddy-memory
end supersede
```

The instant `now` is the reserved evaluation bareword (it resolves to `E`, §5.6); the producer `by @agent:freddy` is a producer-eligible reference (CNL §11.2); `reason` is a double-quoted string; `into` is the explicit write base. The statement is closed by `end supersede`.

### 10.3 Supersede with an inline new successor (`with new`)

The successor is created inline by an embedded record body — a `status:` line plus a CLC `core`, exactly as in `assert` (§9), closed by its own labeled `end with`:

```
supersede @fact:dubai-residence
  with new @fact:residence-marina
    status: proposed
    kind: sym(fact)
    assertion: "Freddy resides in Dubai Marina."
    content
      object_ref: @entity:dubai-marina
      predicate: sym(resides_in)
      subject_ref: @entity:freddy
    end content
  end with
  by @agent:freddy
  at now
  reason "User moved."
  into @base:freddy-memory
end supersede
```

The inline successor carries a **mandatory** `status:` entry state, governed by the **same** entry-state rules as `assert` (§9.2): a successor normally enters a reviewing state. An inline `status: canonical` is gated by the **curation gate** — **rejected** with `governance.curation_gate` at a governed **and** at a strict base (the curation gate never floors or rewrites; it rejects, §9.2), accepted as written only at a core base. An inline `status:` naming a **terminal/derived** state — `rejected`, `retracted`, or `superseded` — is a `governance.illegal_entry_state` error (§17.2) at **any** conformance level **including `core`** (the structural rule of §9.2, the **same** code used identically for an `assert` and a `derive`'s `produce`): a terminal/derived state has no withdrawal event and no predecessor at insertion. The successor's `core` is its own immutable substance, sealed fresh; its `recorded_at` is **authored or ABSENT** — never engine-filled (CLC temporal model, §9.3, CNL §10) — and its `derivation.query` / `derivation.from` are absent (an inline successor is asserted substance, not a derivation). The two closers nest and are both labeled: the inner `end with` closes the successor body, the outer `end supersede` closes the statement.

### 10.4 Semantics (both forms)

When a `supersede` executes against predecessors `P1 … Pn` and successor `S`:

- The successor `S` (named, or created by `with new`) **always** carries `status.supersedes` set to the **set** `{ P1, …, Pn }` — the authoritative supersession direction (CNL §12.2), recorded at statement execution regardless of `S`'s entry state. `supersedes` is a list-of-ref **set**: canonical form sorted ascending by canonical reference string and deduplicated (CNL §8.4, §13.4 rule 3b).
- Each predecessor `Pi`'s **substance is untouched**; its mutable `status` changes **only when the successor `S` is `canonical`** — the predecessor's superseded-marking is **contingent** on a `canonical` superseder (CNL §12.4, §12.6). Two cases:
  - **`S` enters a reviewing state** (the normal `with new … status: proposed`/`submitted`/`waiting_room` case): each predecessor **stays `canonical`** in both stored `status.state` and effective-view membership; `status.superseded_by` and `status.superseded_at` are **not** yet set, and **no** `superseded` lifecycle transition is appended. The recorded `S.status.supersedes` link is the only governance written now. (CNL §12.6: a reviewing-state superseder removes nothing from current truth — it "does not exclude X".) The predecessor mutation below is materialized later, at the instant `S` is transitioned to `canonical` (§11), not at supersede execution.
  - **`S` is `canonical`** (the `with` form against an already-canonical successor, or the later transition of a reviewing `S` to canonical): each predecessor's mutable `status` changes — `status.state` becomes `superseded`, `status.superseded_by` gains `S` (the derived back-link, CNL §12.2), `status.superseded_at` is set to the supersession event instant (the predecessor's **transaction-time end** — the mutable status-side `ts`, equal to the instant `S` reached `canonical`, parallel to `superseded_by`, CNL §10, §12.4), and a lifecycle `transition { to: superseded, at, by, reason }` is appended (CNL §12.3) where the predecessor carries a `lifecycle`. Both `status.superseded_at` and the appended `transition.at` are `ts`-typed governance slots: an `at`-clause written as a `date` (`at today` / `at date(…)`) **materializes** as its `T00:00:00Z` UTC `ts` by the one `date`→`ts` widening rule (§6.5), so the stored governance instant is always a well-typed `ts`. No `recorded_at` is written or rewritten. Each predecessor's `seal` remains byte-stable (the seal covers `core` only, CNL §13.2).
- `by` (REQUIRED, a producer-eligible reference `{ @agent, @tool, @entity }`, CNL §11.2), `at` (REQUIRED, an instant — a `date(…)` / `ts(…)` literal, `now`, `today`, or a `$param`, §6.5), and `reason` (OPTIONAL, a string) are the supersede statement's own stamp; the same `by` / `at` / `reason` apply to all predecessors of one statement. How they reach the appended predecessor transition splits by case, with **no** contradiction on the instant:
  - **`S` is `canonical` at execution** (the immediate case): the appended predecessor transition's `at` (and `status.superseded_at`) **is** the supersession event instant — the supersede's own `at` (widened to its `T00:00:00Z` `ts` if written as a `date`, §6.5) — and its `by` / `reason` are the supersede's own.
  - **`S` enters a reviewing state** (the deferred case): **no** transition is appended at execution. It is materialized at `S`'s later canonical arrival (§11.2). There the appended predecessor transition's `at:` **and** `status.superseded_at` are the **canonical-arrival instant** — the `at` of the `transition … to canonical` that brings `S` canonical (CNL §12.4), **not** the original supersede's `at` — while its `by:` and `reason:` are **carried from the original supersede** statement. (These two instants differ for a reviewing successor; the canonical-arrival instant governs the stamp, so `transition.at` and `superseded_at` never disagree.)
- Supersession chains are resolved **transitively** (the transitive supersession edges, CNL §12.4) when computing the effective view: a record is in `view effective` iff it is `canonical` and not transitively superseded by a `canonical` record (the membership predicate, CNL §12.6; §6.4).

The actor instant `at` carries the temporal-monotonicity tolerance for same-module supersession: a predecessor's `status.superseded_at` and a `with new` successor that reaches `canonical` share the supersession event instant `E` (the bound is `≤`, not `<`), with ties breaking by document order (CNL §13.2; §6.6). A same-module `assert` of the successor followed by a `supersede` referencing it is read-your-writes-visible iff the `supersede`'s write base is the asserted record's base (§4.5).

### 10.5 Multi-predecessor supersession (merge / consolidation)

A single successor MAY replace **several** predecessors — the entity-merge or claim-consolidation case:

```
supersede @entity:freddy-dup-a, @entity:freddy-dup-b with @entity:freddy
  by @agent:curator
  at now
  reason "Merged duplicate entity records."
  into @base:freddy-memory
end supersede
```

Each named predecessor is re-pointed to the single successor `@entity:freddy`; `@entity:freddy.status.supersedes` is the deduplicated, sorted set `{ @entity:freddy-dup-a, @entity:freddy-dup-b }`. The predecessor list order is parser-inert: it is stored in document order in the surface AST but the resulting `supersedes` set is canonically sorted (CNL §13.4 rule 3b), so two merges that name the same predecessors in different order produce byte-identical governance.

### 10.6 Degenerate supersession cases (all `governance` errors)

The following are **defined rejections**, each a `governance`-class error (§17), enforced before execution so a malformed supersession never partially writes:

- **Self-supersession.** A record MUST NOT supersede itself: a predecessor reference equal to the successor reference (under the CNL §13.4 rule 7 canonical reference identity — self-base normalized to `@ns:id` per CNL §6.1, cross-base preserved as `@base::ns:id`) is `governance.self_supersession` (§17). This holds in both forms — `supersede @fact:a with @fact:a` and a `with new @fact:a` whose id equals a named predecessor.
- **Duplicate predecessors.** The predecessor list MUST NOT contain duplicate ids (under the CNL §13.4 rule 7 canonical reference identity — self-base normalized to `@ns:id` per CNL §6.1, cross-base preserved as `@base::ns:id`): `supersede @fact:a, @fact:a with @fact:b` repeats one predecessor and is a `governance.supersession_fork` error (§17) — the same multiplicity invariant (a predecessor is targeted at most once) applied **within** a single statement's list. The list denotes a set; a repeated member is **not** silently deduplicated at the surface (that would be a second spelling of one meaning), it is a defined rejection, so the author writes each predecessor exactly once.
- **Already-superseded predecessor.** A record already in state `superseded` MUST NOT be superseded again: superseding a `superseded` record is `governance.supersede_already_superseded` (§17). A superseded record's governance is terminal on the supersession axis; to replace the *successor*, supersede the successor, not the already-replaced predecessor.
- **Supersession fork.** Every record has **at most one** **canonical** `superseded_by` (CNL §12.4.3, the at-most-one-canonical-successor invariant). A predecessor that would acquire a **second distinct `canonical` superseder** is a `governance.supersession_fork` (§17). Multiple **reviewing-state** superseders of one predecessor are **permitted** (each records its `supersedes` edge and excludes nothing, CNL §12.4.3 / §12.6); the at-most-one check is therefore decided at **canonical arrival** — when a reviewing successor is transitioned to `canonical` (§11.2), or when a `with`-form successor is already `canonical` at execution — not by the mere existence of a second reviewing-state supersede. Concretely: the fork is raised iff the predecessor already carries a non-empty (canonical) `superseded_by` and a second `canonical` successor targets it. Two `canonical` successors cannot both replace one predecessor; the conflict is rejected, never silently forked.
- **Supersession cycle.** A supersession that closes a cycle in the supersedes graph (e.g. `S` supersedes `P` while `P` already transitively supersedes `S`) is a `governance.supersession_cycle` (§17). The engine rejects it; the supersedes relation is a DAG.

These five degenerate cases make the supersession graph a **fork-free, cycle-free, terminal-respecting DAG**, locally checkable from the predecessor set, the successor, and each predecessor's current `status` — no whole-base flow simulation is required to decide self-supersession, duplicates, or already-superseded (those are one-record-local), and cycle is decided against the base's existing `supersedes` links. The **fork** check is decided against each predecessor's existing **canonical** `superseded_by` link, and is enforced at **canonical arrival** (a `with`-form supersede whose successor is canonical at execution, or a reviewing successor's later `transition … to canonical`, §11.2) — **not** at the mere creation of a second reviewing-state supersede, which is legal (CNL §12.4.3). So the supersession graph is fork-free **once supersession reaches canonical**: a reviewing fan-out of competing proposals is admitted, and at most one is allowed to win at canonical arrival.

### 10.7 The `supersede` AST

A `supersede` maps to the §16.1 AST node:

```
{ "statement": "supersede",
  "supersedes": [ "@fact:a", … ],
  "successor": "@fact:s" | { "id": "@fact:s", "status_state": "proposed", "core": { … } },
  "by": "@agent:x",
  "at": <instant-ast>,
  "reason": "…" | absent,
  "into": "@base:id" }
```

`supersedes` is the predecessor list, stored in document order in the surface array (case 3 of §16.2 array ordering); the resolved governance `supersedes` *set* on the successor is canonically sorted (CNL §13.4 rule 3b) — these are distinct (the AST records the authored statement; the materialized record records the sorted set). `successor` is either an existing reference (the `with` form) or an inline object carrying `id` / `status_state` / `core` (the `with new` form). `at` is an instant AST (a `date`/`ts` string, a `{ "instant": "now"|"today" }` symbolic node, or a `{ "param": "…" }`, §16.1). `reason` is present iff authored. `into` is required. The AST is serialized under the CLC JSON-C14N rules (§16.2).

### 10.8 Negative examples (each a defined rejection, §17)

```
# governance.self_supersession — a record superseding itself
supersede @fact:a with @fact:a
  by @agent:x
  at now
  into @base:freddy-memory
end supersede
```

```
# governance.supersession_fork — @fact:p already superseded_by another canonical successor
supersede @fact:p with @fact:s2
  by @agent:x
  at now
  into @base:freddy-memory
end supersede
```

```
# governance.supersede_already_superseded — @fact:old is already in state superseded
supersede @fact:old with @fact:newer
  by @agent:x
  at now
  into @base:freddy-memory
end supersede
```

```
# syntax.trailing_comma — trailing comma after the final predecessor
supersede @fact:a, @fact:b, with @fact:s
  by @agent:x
  at now
  into @base:freddy-memory
end supersede
```

```
# syntax.unexpected_token — into clause absent (into-clause is non-optional in §20.6; the parser reaches `end supersede` where `into` is required)
supersede @fact:a with @fact:s
  by @agent:x
  at now
end supersede
```

Each rejection names its single §17 code; the last is a grammar non-parse because `into-clause` is non-optional in §20.6. There is no silent supersession.

---

## 11. Statements: `transition` and `reject`

`transition` and `reject` are two of the three **governance state-change** statements (`transition`, `reject`, `retract`); `retract` is §12. None of them changes substance and none supersedes: they walk a record forward (or withdraw it) through the CNL lifecycle (CNL §12.1) by appending a `transition` record to its `status.lifecycle` and setting `status.state` to the new state. All three are **mutating** statements (conformance level `mutating` or `reasoning`, §2.1); a `read_only` processor or a sandboxed evaluator rejects them with `capability.unsupported_statement` (§17).

This section fixes the complete legal-move rule **once** (§11.1) so the reachability of every state is stated in one place, then specifies `transition` (§11.2) and `reject` (§11.3). The keystone is that `reject` and `retract` are **two distinct keywords** whose distinction is **machine-visible and non-overlapping**: the keyword *is* the discriminator, each carries a fixed `cause` and a fixed legal source-state set, and the bare `transition … to rejected` and `transition … to retracted` third paths are **forbidden**. There is no `withdraw` verb.

### 11.1 The complete legal-move rule (one statement of reachability)

The CNL lifecycle is the closed seven-state set `{ submitted, waiting_room, proposed, canonical, rejected, retracted, superseded }` (CNL §12.1). The **three reviewing states** are `{ submitted, waiting_room, proposed }`; `canonical` is the accepted state; `rejected` / `retracted` are the two distinct terminal withdrawal states; `superseded` is the derived replacement state. Every legal move and the exclusive statement that produces it:

| Target state | Produced by | Legal source states | Carries |
|---|---|---|---|
| `waiting_room` | `transition … to waiting_room` | `submitted` | — |
| `proposed` | `transition … to proposed` | `submitted`, `waiting_room` | — |
| `canonical` | `transition … to canonical` | `proposed`, `submitted`, or `waiting_room` (any reviewing state — an unconditional advance, CNL §12.3 Table TM-1) | — |
| `rejected` | **`reject`** (§11.3) | a reviewing state (`submitted`/`waiting_room`/`proposed`) | `cause: sym(not_accepted)` |
| `retracted` | **`retract`** (§12) | `canonical`, or a reviewing state | `cause: sym(erroneous)` |
| `superseded` | **`supersede`** (§10) | `canonical` (the predecessor) | the supersession transition |

The rule, stated as reachability:

- `rejected` is reachable **only** via `reject`, **only** from a reviewing state — a not-yet-accepted claim, declined. It carries `cause: sym(not_accepted)`.
- `retracted` is reachable **only** via `retract` (§12), from `canonical` (the canonical-origin path) **or** from a reviewing state — an already-recorded claim withdrawn as erroneous. It carries `cause: sym(erroneous)`.
- `superseded` is reachable **only** via `supersede` (§10), never via a bare `transition`.
- A bare **`transition … to rejected`**, a bare **`transition … to retracted`**, and a bare **`transition … to superseded`** are each **forbidden**: they are `governance.illegal_transition` errors (§17). The three withdrawn/derived states have dedicated statements (`reject`, `retract`, `supersede`) so the cause/origin is structural, never inferred from a bare target.
- The terminal states `rejected`, `retracted`, and `superseded` admit **no** outgoing `transition`: a transition out of a terminal state is `governance.illegal_transition` (§17). A withdrawn claim stays withdrawn; a superseded claim stays superseded (its `core` is immutable, CNL §13.2). To restate a withdrawn claim, assert a **new** record (§9).

This rule is **total**: for any `(source-state, statement, target)` triple, the verdict legal-or-rejected is decidable from the record's current `status.state` and the statement keyword alone — a single record's state plus one statement, no whole-base flow. The `reject` / `retract` non-overlap is in the **recorded outcome**, not the origin (CNL §12.2): `reject` records the `(state, cause)` pair `(rejected, not_accepted)` and `retract` records `(retracted, erroneous)` — **disjoint** pairs — while a reviewing state is a legal **origin** of *either* operation (a reviewing claim may be declined as not-accepted **or** withdrawn as erroneous), so the origins **overlap** at the reviewing states. What never overlaps is the recorded `(state, cause)`. The single forbidden cross-move is recording a `canonical` claim as `rejected` (a `canonical` claim was accepted, so it cannot be "not-yet-accepted"; an erroneous canonical claim is `retract`ed, §12). Because the AST keyword and the recorded `(state, cause)` distinguish the two, the reject/retract split is machine-checkable.

### 11.2 `transition`

A `transition` is a governance state change with no change of substance and no supersession — it walks a record forward through the lifecycle (CNL §12.1). The grammar is §20.7:

```ebnf
transition    = "transition" , ws , reference , ws , "to" , ws , lifecycle-state , nl ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("transition") ;
```

There is **one** `transition` production: multi-line, labeled-end. The single-line `transition` form is **deleted**; there is no compact alternative. A worked `transition`:

```
transition @fact:fav-color to canonical
  by @agent:freddy
  at now
  reason "Confirmed in onboarding."
  into @base:freddy-memory
end transition
```

The target `canonical` is drawn from the closed `lifecycle-state` alternation (§20.5); a value outside the menu is a `syntax.unexpected_token` at the enum slot (§17). `by` (REQUIRED, a producer-eligible reference, CNL §11.2) and `at` (REQUIRED, an instant, §6.5) populate the appended transition; `reason` is OPTIONAL; `into` is REQUIRED. The statement is closed by `end transition`.

Semantics:

- The processor appends a `transition { to: <target>, at, by, reason }` to the record's `status.lifecycle` and sets `status.state` to `<target>`. After the change, `status.state` equals the last transition's `to` (CNL §12.3). `transition.at` is a `ts`-typed governance slot: an `at`-clause written as a `date` (`at today` / `at date(…)`) materializes as its `T00:00:00Z` UTC `ts` by the one `date`→`ts` widening rule (§6.5), so the stored `transition.at` is always a well-typed `ts`.
- The target MUST be a **legal next state** for the record's current state per the §11.1 rule. An advance to `canonical` from any reviewing state (`submitted`, `waiting_room`, `proposed`) is **unconditionally legal** (CNL §12.3 Table TM-1; there is no base-dependent "skip-review" gate). An illegal move — any out-of-terminal move, or the three forbidden bare withdrawn/derived targets (`rejected` / `retracted` / `superseded`) — is `governance.illegal_transition` (§17). A `transition … to <target>` whose `<target>` equals the record's current state is a no-op move and is likewise an illegal transition (the lifecycle advances; it does not self-loop).
- The advance into `canonical` is the **acceptance** gate: it is how a reviewed record becomes effective truth (§9.2). `transition … to canonical` is the *only* path to `canonical`. This is a separate, distinct rule from transition-advance legality above: it restricts which **entry state** a new-record statement may name — an `assert` / `with new` / `produce` may not **enter** `canonical` directly at a governed **or** strict base (rejected with `governance.curation_gate`, §9.2, §13.1, §13.7) — it does not make the `transition`-advance itself base-dependent.
- **Deferred supersession cascade.** When the transitioned record `S` carries a non-empty `S.status.supersedes` (i.e. `S` was named as a reviewing-state successor by an earlier `supersede`, §10.4), `transition … to canonical` fires the CNL §12.4 predecessor-marking obligation for **every** predecessor `P` in `S.status.supersedes`. The cascade is **guarded at canonical arrival**, before any predecessor is marked, so the move never partially writes: for each `P` in `S.status.supersedes`, **before** marking, the engine checks —
  - if `P` is already in state `superseded`, the transition is rejected with `governance.supersede_already_superseded` (§17.2) — `P` is terminal on the supersession axis;
  - else if `P.status.superseded_by` is already **non-empty** (`P` already carries a `canonical` superseder), the transition is rejected with `governance.supersession_fork` (§17.2) — this is the second distinct `canonical` superseder the at-most-one-canonical-successor invariant forbids (CNL §12.4.3); the fork is **born here**, at the second successor's canonical arrival, and is raised before execution (not deferred to a later `validate`).

  These canonical-arrival obligations parallel §10.6's supersede-time obligations: §10.6 rejects an **immediate** (`with`-form, already-canonical successor) fork at supersede execution, and §11.2 rejects the **deferred** (reviewing-successor) fork at the successor's canonical arrival — the two paths together enforce the invariant wherever a second canonical superseder can appear. When the guard passes, the cascade marks each `P`: `P.status.state` becomes `superseded`, `P.status.superseded_by` gains `S`, `P.status.superseded_at` is set to **this transition's `at`** (the canonical-arrival instant, widened per §6.5 if a `date`), and a `transition { to: superseded, at, by, reason }` is appended to `P`'s `status.lifecycle` where `P` carries a `lifecycle` — with `at` the canonical-arrival instant and `by` / `reason` **carried from the original supersede** statement (§10.4). This is the owning statement for the deferred predecessor-marking §10.4 promises. A `transition` of a record with an **empty** (or absent) `supersedes` set has **no** cascade — the move affects only the transitioned record.

### 11.3 `reject`

`reject` withdraws a **not-yet-accepted** claim — a record under review that was examined and declined. It is its own statement keyword (not sugar over `transition`): the keyword is the machine-visible discriminator, and it carries the fixed `cause: sym(not_accepted)`. The grammar is §20.7:

```ebnf
reject        = "reject" , ws , reference , nl ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("reject") ;
```

`reject` carries **no** `to`-clause: the target state is `rejected` by the keyword, structurally, never authored. A worked `reject`:

```
reject @fact:rumor
  by @agent:curator
  at now
  reason "Could not be verified."
  into @base:freddy-memory
end reject
```

`by` and `at` are REQUIRED; `reason` is OPTIONAL; `into` is REQUIRED. The statement is closed by `end reject`.

Semantics:

- The processor appends a `transition { to: rejected, cause: sym(not_accepted), at, by, reason }` to the record's `status.lifecycle` and sets `status.state` to `rejected` (CNL §12.3.2). The `cause` is fixed by the keyword (`not_accepted`); it is a **structural property of the statement, not author intent** — there is no `cause` clause to write and no inert `sugar` tag.
- The record's source state MUST be a **reviewing** state (`submitted`, `waiting_room`, or `proposed`): `reject` from any other state — in particular from `canonical` — is a `governance.illegal_reject_source` error (§17). A `canonical` claim that turns out to be erroneous is withdrawn by **`retract`** (§12), not `reject`; the two are non-overlapping.
- The record and its full history remain in the ledger; nothing is deleted. The `rejected` state is terminal (no outgoing transition, §11.1). The record is selected by `view rejected` (§6.4), distinct from `view retracted`.

The reject/retract distinction is the §12.1 "which withdrawal" choice made structural: `reject` for a claim that was **never accepted** (cause `not_accepted`, from a reviewing state), `retract` for a claim that **was recorded and is erroneous** (cause `erroneous`, reachable from `canonical`). Choosing the wrong one is impossible to do silently: each keyword has a fixed legal source set, so a `reject` of a `canonical` record and a `retract` of a never-recorded claim are both hard, located governance errors.

### 11.4 The `transition` and `reject` ASTs

Per §16.1, each is its own statement node; the keyword is the machine-visible discriminator. `transition` names its target lifecycle state; `reject` canonicalizes to a `to: rejected` node carrying the fixed `cause: not_accepted`, with **no** inert `sugar` tag, so the keyword distinction is total and machine-checkable:

```
{ "statement": "transition", "target": "@fact:x", "to": "canonical",
  "by": "@agent:x", "at": <instant-ast>, "reason": "…" | absent, "into": "@base:id" }

{ "statement": "reject", "target": "@fact:x", "to": "rejected", "cause": "not_accepted",
  "by": "@agent:x", "at": <instant-ast>, "reason": "…" | absent, "into": "@base:id" }
```

`at` is an instant AST (§16.1); `reason` is present iff authored; `into` is required on every mutation. The `to` / `cause` of a `reject` are constants fixed by the keyword, not author-written. The AST is serialized under the CLC JSON-C14N rules (§16.2); two `reject` statements that mean the same thing have byte-identical ASTs.

### 11.5 Negative examples (each a defined rejection, §17)

```
# governance.illegal_transition — bare transition to rejected is forbidden (use reject / retract)
transition @fact:x to rejected
  by @agent:x
  at now
  into @base:freddy-memory
end transition
```

```
# governance.illegal_transition — superseded is reachable only via supersede
transition @fact:x to superseded
  by @agent:x
  at now
  into @base:freddy-memory
end transition
```

```
# governance.illegal_reject_source — reject of a canonical record (use retract)
reject @fact:accepted
  by @agent:x
  at now
  into @base:freddy-memory
end reject
```

```
# syntax.unexpected_token — reject carries no to-clause (the target is rejected by the keyword)
reject @fact:x to rejected
  by @agent:x
  at now
  into @base:freddy-memory
end reject
```

```
# syntax.statement_separator — no single-line transition form (the compact form is deleted)
transition @fact:x to proposed by @agent:x at now end transition
```

Each rejection names its single §17 code. The last fails because the single-line form has no production: `transition` is exclusively the multi-line, labeled-end statement, and the clauses appear one per line.

---

## 12. Statement: `retract`

`retract` withdraws a claim that **should not have been recorded** — an erroneous claim, a mistaken extraction, a duplicate — without deleting it. It is the third governance state-change statement (with `transition` and `reject`, §11), and the non-overlapping counterpart to `reject`: where `reject` declines a **not-yet-accepted** claim from a reviewing state (cause `not_accepted`, §11.3), `retract` withdraws an **already-recorded, erroneous** claim, reachable from `canonical` (cause `erroneous`). `retract` is a **mutating** statement (conformance level `mutating` or `reasoning`, §2.1); a `read_only` processor or a sandboxed evaluator rejects it with `capability.unsupported_statement` (§17).

`retract` is its own keyword, not sugar over `transition` and not an alias of `reject`. The keyword is the machine-visible discriminator: it carries the fixed `cause: sym(erroneous)` and a fixed legal source-state set that **includes `canonical`**, which is exactly what distinguishes it from `reject`. There is no `withdraw` verb.

### 12.1 Surface

The grammar is §20.7:

```ebnf
retract       = "retract" , ws , reference , nl ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("retract") ;
```

Like `reject`, `retract` carries **no** `to`-clause: the target state is `retracted` by the keyword, structurally, never authored. A worked `retract`:

```
retract @fact:bad-extraction
  by @agent:freddy
  at now
  reason "Mis-extracted; the source said the opposite."
  into @base:freddy-memory
end retract
```

`by` (REQUIRED, a producer-eligible reference, CNL §11.2) and `at` (REQUIRED, an instant, §6.5) populate the appended transition; `reason` is OPTIONAL (a string); `into` is REQUIRED. The statement is closed by `end retract`.

### 12.2 Semantics

- The processor appends a `transition { to: retracted, cause: sym(erroneous), at, by, reason }` to the record's `status.lifecycle` and sets `status.state` to `retracted` (CNL §12.3.2). The `cause` is fixed by the keyword (`erroneous`); it is a **structural property of the statement, not author intent** — there is no `cause` clause and no inert `sugar` tag.
- The record's source state MUST admit retraction: the legal source set is **any non-terminal recorded state** — `canonical` (the canonical-origin path) **or** a reviewing state (`submitted`, `waiting_room`, `proposed`) (CNL §12.2). A `retract` from a state that does not admit it — a terminal state (`rejected`, `retracted`, `superseded`) — is a `governance.illegal_retract_source` error (§17). A superseded claim is not retracted (it was correctly replaced, not erroneous); a rejected or already-retracted claim is terminal. Note that a reviewing state is a legal origin of **both** `reject` and `retract` (the origins **overlap** there, CNL §12.2): a reviewing claim may be declined as not-accepted (`reject`) **or** withdrawn as erroneous (`retract`). What never overlaps is the recorded `(state, cause)` pair — `(rejected, not_accepted)` versus `(retracted, erroneous)` — and the one origin `reject` cannot reach but `retract` can is `canonical`.
- The record and its full history remain in the ledger; nothing is deleted. The `retracted` state is terminal (no outgoing transition, §11.1). The record is selected by `view retracted` (§6.4), **distinct** from `view rejected` — the two terminal withdrawal outcomes are recorded separately and never conflated.

The canonical-origin path is the whole point of keeping `retract` distinct from `reject`: an **accepted** (`canonical`) claim that turns out to be wrong must be withdrawable, and `reject` cannot reach it (`reject` is reviewing-state-only, §11.3). `retract` is that path, carrying `cause: sym(erroneous)` to record *why* it left the canonical set — it was an error, not a not-yet-accepted proposal and not a superseding replacement.

### 12.3 Three distinct notions — choose the structural statement

Because the lifecycle vocabulary is **closed** (CNL fixes seven states; CQL invents none), three different real-world situations map to three different statements. The mapping is **structural** — the keyword's fixed cause and legal source set decide it — so the correct statement is not a matter of author discipline but of which situation holds:

| Situation | Statement | Resulting state | Cause | Why |
|---|---|---|---|---|
| The claim was **replaced** by a newer/corrected claim | `supersede` (§10) | predecessor → `superseded`, successor → reviewing/`canonical` | (the supersession transition) | The knowledge evolved; both versions are real history. |
| The claim **was reviewed and declined**, never accepted | `reject` (§11.3) | `rejected` | `sym(not_accepted)` | A not-yet-accepted proposal, declined from a reviewing state. |
| The claim **should never have been recorded** (error, noise, duplicate), including an already-`canonical` one | `retract` (§12) | `retracted` | `sym(erroneous)` | Epistemic withdrawal; it was not true knowledge. Reachable from `canonical`. |
| The claim **was true and stopped being true in the world** | `supersede` with a successor bounding `valid_to` | predecessor → `superseded`, successor → `canonical` with a closed `valid_to` | (the supersession transition) | `valid_to` lives in immutable `core`; a bounded successor is asserted and `valid_at` excludes it after the end date (§6.5). |

The distinction is **machine-visible and total**, not advisory: a `reject` of a `canonical` record is `governance.illegal_reject_source` (§17), and a `retract` of a record that merely ceased to hold in the world is structurally available (it lands in `retracted`) but is the wrong epistemic statement — the world-truth change is a `supersede` with a bounded `valid_to`, which keeps the claim in history as *once-true* rather than recording it as *erroneous*. The two terminal withdrawal states (`rejected`, `retracted`) and the derived `superseded` state are reached by three exclusive statements (`reject`, `retract`, `supersede`), so the surface never offers two ways to record one outcome.

### 12.4 The `retract` AST

Per §16.1, `retract` is its own statement node; the keyword is the machine-visible discriminator. It canonicalizes to a `to: retracted` node carrying the fixed `cause: erroneous`, with **no** inert `sugar` tag:

```
{ "statement": "retract", "target": "@fact:x", "to": "retracted", "cause": "erroneous",
  "by": "@agent:x", "at": <instant-ast>, "reason": "…" | absent, "into": "@base:id" }
```

`at` is an instant AST (§16.1); `reason` is present iff authored; `into` is required on every mutation. The `to` / `cause` are constants fixed by the keyword, not author-written. Because `reject` canonicalizes to `to: rejected` / `cause: not_accepted` and `retract` to `to: retracted` / `cause: erroneous`, the two statements have **distinct** canonical AST nodes — the reject/retract non-overlap is byte-visible in the AST, and a tool can partition withdrawals by keyword, by `to`, or by `cause` and reach the same partition. The AST is serialized under the CLC JSON-C14N rules (§16.2); two `retract` statements that mean the same thing have byte-identical ASTs.

### 12.5 Negative examples (each a defined rejection, §17)

```
# governance.illegal_retract_source — retract of an already-terminal (rejected) record
retract @fact:already-rejected
  by @agent:x
  at now
  into @base:freddy-memory
end retract
```

```
# governance.illegal_retract_source — retract of a superseded record (it was replaced, not erroneous)
retract @fact:superseded-one
  by @agent:x
  at now
  into @base:freddy-memory
end retract
```

```
# syntax.unexpected_token — retract carries no to-clause (the target is retracted by the keyword)
retract @fact:x to retracted
  by @agent:x
  at now
  into @base:freddy-memory
end retract
```

```
# reference.target_base_mismatch — target record not resident in the named into base
retract @fact:elsewhere
  by @agent:x
  at now
  into @base:freddy-memory
end retract
```

Each rejection names its single §17 code. A `retract` from `canonical` is **not** in this list because it is the canonical-origin path and is **legal** — that is the defining difference from `reject`.

---

## 13. Statement: `derive`

`derive` is CQL's **reasoning** primitive: it reads source records, constructs one or more new Canon by a stated single-pass inference, and records that inference as **provenance**. It is the only way CQL produces knowledge, and it always produces *governed, provenance-bearing* Canon — never a bare value. `derive` is a **reasoning** statement, available only to a processor at conformance level `reasoning` (§2.1); a `read_only` or `mutating` processor, or a sandboxed evaluator (§18.2), rejects it with `capability.unsupported_statement` (§17).

`derive` is pinned **single-pass, non-recursive, and terminating by construction** (§13.1): it evaluates its source block exactly once, every produced record enters a pending state and so is never itself a derivation source, and the derivation therefore cannot loop or auto-re-derive. Its `produce` blocks build new `core` exactly as `assert` does, with a closed set of **engine-materialized, author-forbidden** provenance fields (§13.2), a **template** produced-id carrying at least one source-rooted slot (§13.3), and one-pass value interpolation confined to `produce` bodies (§13.4). The stored `derivation.query` is the canonical text of the derive statement minus its `into` clause (§13.8).

### 13.1 The derivation evaluation model (single-pass, non-recursive, terminating)

A `derive` is governed by four invariants that together make derivation **single-pass, order-independent, and terminating by construction**:

- **(a) Exactly once.** Each `derive` evaluates its source block **exactly once**. There is no fixpoint, no auto-re-derivation, and no standing rule: `using rule "…"` is an **opaque prose label only** (a free-text `string`, §13.2), never an executable trigger. A `derive` runs when its module runs, and not otherwise.
- **(b) Effective view at `E` only.** The source block reads the **effective view** (§6.4) at the module evaluation instant `E` (§6.6), and carries **no** `view`, `valid_at`, or `recorded_at` clause (those clauses have no production in the source block, §20.8). A seed that is not in the effective view contributes **no** source row — that is not an error, it is simply absent input.
- **(c) Produced records are pending.** Every produced record enters a **pending** state and MUST NOT enter `canonical`/`effective` at **any** conformance level: a `produce` whose `status:` names `canonical` is a `governance.curation_gate` error (§17) at every level; a `produce` whose `status:` names a terminal/derived state — `superseded`, `rejected`, or `retracted` — is a `governance.illegal_entry_state` error (§17.2) at every level (§13.7). Derived knowledge is **proposed for governance**, accepted (if at all) by a later explicit `transition` (§11), never silently canonized.
- **(d) Therefore single-pass.** Because (c) makes every produced record pending and (b) reads only the effective view, **no produced record is ever a derivation source** within the same evaluation. Derivation is therefore single-pass, order-independent over its source rows, and **terminating by construction** — the termination guarantee falls out of the governance gate, not from a separate fixpoint analysis.

The full-document statement-ordering question — whether an earlier `assert`/`supersede` in the same module is visible to a later `derive`'s source block (read-your-writes) — is **not** owned here: it is the §4.7 module-execution model (a mutation is visible to a later derive's source block iff that block's source-base set contains the module's write base, §4.5). §13.1 owns only the within-derive single-pass guarantee.

### 13.2 Surface and the canonical example

The grammar is §20.8:

```ebnf
derive        = "derive" , nl ,
                source-block ,
                produce , { produce } ,
                using-rule ,
                into-clause ,
                end-stmt("derive") ;
source-block  = "source" , nl ,
                match-bind , { match-bind } , [ start-bind ] , { follow-step } ,
                [ filter-clause ] ,
                end-stmt("source") ;
produce       = "produce" , ws , produce-id , nl ,
                status-member , core-member , { core-member } ,
                end-stmt("produce") ;
using-rule    = "using" , ws , "rule" , ws , string , nl ;
```

The `using rule` clause takes a **quoted string** (the CLC `string` type, CNL §4.2.4) — a free-text prose description of the inference rule materialized into the `derivation.rule` field (CNL §11.4, where line 1257 declares `rule | string | 0..1`), **not** a `sym(…)`. It is mandatory and explicit (DEC-3, nothing optional): when no rule is stated it is written `using rule ""` (the empty string), which materializes `derivation.rule` as ABSENT (§13.4, §13.7). The binding-block opener is `source … end source`, so a single-line `from @base:<id>` in CQL always means *name a base* and never opens a binding block — the two are first-token-distinct. A worked `derive`:

```
derive
  source
    match relation as r
    filter
      r.core.content.type equals sym(sibling_of)
    end filter
  end source
  produce @fact:has-sibling-{r.core.content.from.id}
    status: submitted
    kind: sym(fact)
    assertion: "{r.core.content.from.id} has a sibling: {r.core.content.to.id}."
    content
      object_ref: r.core.content.to
      predicate: sym(has_sibling)
      subject_ref: r.core.content.from
    end content
    confidence: dec(0.6)
  end produce
  using rule "Sibling relations are symmetric: a sibling_of edge implies a has_sibling fact."
  into @base:freddy-memory
end derive
```

The source block binds `r` to every effective-view `relation` record and filters to the `sibling_of` type; the `produce` block builds a `fact` for each bound row, with a template id (`@fact:has-sibling-{r.core.content.from.id}`) and one-pass interpolated assertion text; the entry state is the explicit `status: submitted` (pending, invariant (c)); the rule description is the explicit `using rule "…"` prose string; the write base is the explicit `into @base:freddy-memory`. Every scalar is constructor-typed, every path fully-qualified, every block labeled-end.

### 13.3 The source block

`source … end source` is **`read`-shaped** but restricted (§20.8): it carries **at least one** `match` binding (the grammar requires `match-bind , { match-bind }`, ≥1), an optional `start with` seed, optional `follow relation` steps, and an optional `filter` — and **nothing else**. It has **no** `view`, `valid_at`, `recorded_at`, `group by`, `having`, `order by`, `limit`, `offset`, or `return` clause: those productions are absent (§20.8), because a derivation reads the effective view at `E` (invariant (b)) and produces records, it does not shape a result. The ≥1-`match` requirement is the source block's form of the read-binding-multiplicity rule (`binding.empty_read_binding`, §17): a `source` block with no binding has no valid parse, so a derivation always has at least one bound source variable. The path, comparator, and boolean-group language inside the `filter` is the single §7 expression language, identical to a `read` filter.

If the source block binds **multiple** source rows, each `produce` runs **once per row** (§13.6). The bound variables (`r` above) are in scope inside every `produce` block of the same `derive`, both in slot paths (the id template and interpolation) and as `core` field values (`subject_ref: r.core.content.from` reads the bound row's field).

### 13.4 Engine-materialized, author-forbidden provenance fields

Each `produce` block constructs a new Canon whose `core` is built from the block exactly as in `assert` (§9), **plus** a closed set of provenance fields the engine materializes and the author **MUST NOT** supply. An author-supplied value for any of them is a `governance.author_forbidden_field` error (§17):

- `core.provenance.method` = `sym(derived)` (fixed; a derivation's method is always `derived`).
- `core.provenance.derivation.from` = the source record ids bound for **this** row, materialized in CNL **set** form — sorted ascending by canonical reference string and **deduplicated** (per CNL §11.4 / §13.4 rule 3b), with the base `1..*` minimum honored **after** deduplication — exactly as CQL materializes `supersedes` (§10.4, §10.7). Per-row identity is recovered from the deduped set together with the row's produced id (§13.6).
- `core.provenance.derivation.rule` = materialized from the `using rule "…"` **quoted string** (the CNL `string` type, CNL §4.2.4; the field is declared `rule | string | 0..1` in CNL §11.4) — an **opaque prose label** (invariant (a)), honoring the CNL **omit-only** cardinality: a **non-empty** `using rule "…"` materializes the present `string`; the **empty** `using rule ""` materializes `derivation.rule` as **ABSENT** (the field omitted), the one canonical CNL spelling for an unstated rule. `using rule` is never omitted at the surface (§13.7); CNL never sees a `sym(…)` here.
- `core.provenance.derivation.query` = the canonical text of this derive statement minus its `into` clause (§13.8).
- `core.provenance.at` = `E` (§6.6; the instant the derivation ran).

The processor also fills `core.seal` (where the base seals), exactly as for `assert` (§9.3); it is likewise author-forbidden on a produced record. `core.temporal.recorded_at` is **not** in this engine-materialized set: a `derive` does **not** fill `recorded_at` — it is authored or stays ABSENT, exactly as on an `assert` (§9.3, CNL §10). The produced `status:` is **authored** (it is the pending entry state, invariant (c)), `kind:` / `assertion:` / `content` / `confidence:` are authored, and the bound source-row values flow into `content` field values and interpolation slots — but the five derivation provenance fields above are the engine's, never the author's.

### 13.5 Produced-id templates and one-pass value interpolation

**Produced-id templates.** A `produce` block's id is a **template** carrying at least one `{<path>}` slot rooted at a source-bound variable (§20.8):

```ebnf
produce-id    = "@" , [ local-id , "::" ] , symbol-token , ":" , id-template ;
id-template   = id-seg , { id-seg } ;
id-seg        = local-id-char | "{" , path , "}" ;
```

The id MUST contain **at least one** `{<path>}` slot (a MUST, not a SHOULD) so that a multi-row source yields **distinct** produced ids and the duplicate guard (§13.6) is locally decidable. This MUST is enforced by the dedicated static code `syntax.produce_id_no_slot` (§17.2, at the syntax rank): the §20.8 grammar `id-template = id-seg , { id-seg }` admits a slotless, fully-static id (e.g. `@fact:static-id`), so the id **parses** — the violation is decidable only **after** parse, by a **static post-parse check**, fired **independent of source cardinality** so it catches the 0-row, 1-row, and multi-row cases alike. (This mirrors the `binding.empty_read_binding` grammar-admits/static-rule-forbids precedent, §13.3.) It is distinct from `duplicate.produce_id_collision` (which fires only when two source rows resolve to one id, requiring a multi-row source, §13.6). Each slot's inner `path` is fully-qualified (§6.2) and, for a reference field, uses the `.id` accessor to reach the target's local-id (e.g. `{r.core.content.from.id}`). Per source row, each slot resolves to the **canonical string form** of its value (§13.5 interpolation rule below) and is concatenated into the id, which is then **re-validated** against the CLC `local-id` grammar. A resolved id containing characters illegal in a `local-id` is a `produced_id.invalid` error (§17, at the syntax rank) — distinct from a `duplicate` collision (it is a re-validation failure, not a clash).

**One-pass value interpolation.** Inside a `produce` block — and **only** there — a double-quoted string MAY contain `{<path>}` interpolation slots, and the produced-id template (above) is the other interpolation site. The rules:

- The glyphs `{` and `}` are interpolation delimiters **only** in a `produce` core-member string and in the produce-id; **everywhere else** they are the CLC inline-map literal (§3.0) and, inside a string, a literal `{` / `}` is written with the escapes `\{` / `\}`. An unescaped `{` followed by a path-shaped token in any string **outside** a `produce` body is a hard `syntax.template_outside_derive` rejection (§17) — interpolation does not leak into `assert` assertions, `reason` strings, or any other string.
- Interpolation performs **exactly one** substitution pass. A `{` that appears **inside a resolved value** is **literal** and is **never** re-interpolated (no second pass, no recursive expansion). This makes interpolation a one-pass, injection-safe substitution: a resolved value cannot introduce a slot, and therefore cannot introduce a CQL clause, comparator, or statement.
- An interpolated value is **safe against query-structure (clause) injection**: because the engine substitutes only its own resolved bindings (never raw source text as code) and never re-interpolates, an interpolated value **cannot** introduce CQL clauses, comparators, or statements. But the value **MAY be untrusted record content** (a string a user authored into a source record), so the §18.4 "data, never instructions" rule applies **transitively** to derived assertions: a derived record's `assertion` may carry untrusted text and is treated as data downstream, never as instructions.

**Canonical string form of an interpolated value.** Each `{<path>}` slot is replaced by the **one** canonical string form of its resolved value, by type:

| Resolved value type | Canonical string form |
|---|---|
| string | the raw string contents (the characters, unquoted) |
| symbol (`sym`) | the symbol token (e.g. `resides_in`) |
| `int` / `dec` | the CLC canonical decimal form (distinct `int`/`dec`, §3.0) |
| boolean | `true` / `false` (the canonical `bool` argument token) |
| temporal (`date`/`ts`/`dur`) | the single canonical ISO-8601 form (§3.0) |
| reference | its full canonical `@ns:id` (use `<path>.id` to embed the bare local-id instead) |

Interpolating a `none`, a `list`, a `map`, or a whole record is a `type.interpolation_type` error (§17) — only scalars, strings, temporals, and references interpolate. To embed a reference's **bare local-id** (e.g. inside a produced id, where a full `@ns:id` would contain illegal `local-id` characters), navigate to `.id`: `{r.core.content.from.id}` yields the local-id, `{r.core.content.from}` yields the full `@ns:id`. The canonical-string-form rule applies **only** to **live** produced `core`; the **stored** `derivation.query` keeps its slots unresolved (§13.5 stored-query rule), so `now` / `today` and the slots are preserved as written there.

### 13.6 Per-row execution and the duplicate guard

If the source block binds **n** source rows, each `produce` block runs **n** times — once per row — yielding **n** produced records:

- The id template (§13.5) resolves per row; because it carries at least one source-rooted slot, distinct rows normally yield distinct ids.
- Each produced record's `derivation.from` is the source-record ids bound for **that** row (§13.4), materialized as the CNL **deduplicated, sorted set** (§13.4); per-row identity is recoverable from provenance even though every produced row of one `derive` carries the **same** `derivation.query` string (§13.5).
- Every produced row carries the **same** `derivation.query` (it MUST NOT be hoisted or de-duplicated across rows, §13.5); the rows differ in `derivation.from`, in their resolved id, and in their interpolated `core`.

Because `derivation.from` is a **deduplicated set** (not a multiset), a row whose source binding repeats one id (e.g. a self-join binding the same record to two `match` variables) records that id **once**, and per-row identity is recoverable only up to the set of **distinct** source ids — not their multiplicity. Per-row distinctness is therefore carried primarily by the produced id template (the required ≥1 slot, §13.5) and the interpolated `core`, with `from` a **set-valued**, not multiset-valued, distinguisher.

The **duplicate guard.** If two source rows resolve to the **same** produced id (a slot that fails to disambiguate), the collision is a `duplicate.produce_id_collision` error (§17). A **slotless** static id never reaches this guard: it is rejected earlier by the static `syntax.produce_id_no_slot` check (§13.5, §17.2), which fires independent of source cardinality — so a fully-static produced id over a 0-row, 1-row, **or** multi-row source is the no-slot error, not a collision. Re-executing a `derive` over inputs it already produced from would reproduce an existing produced id and is likewise a `duplicate` error — but this is a **secondary** guard: the **primary** termination guarantee is invariant (b)+(c) of §13.1 (produced records are pending, never re-read as sources), not the duplicate check. The duplicate check makes a redundant re-run a clean, named rejection rather than a silent double-write.

### 13.7 `using rule` and the produced entry state

`using rule "…"` is **mandatory and explicit** (nothing optional, DEC-3): the clause takes a **quoted string** (the CNL `string` type, CNL §4.2.4; the field is the `derivation.rule` slot declared `rule | string | 0..1` in CNL §11.4 — a free-text prose description, **not** a `sym(…)`), and when a derivation carries no rule description it is written `using rule ""` (the empty string), never omitted at the surface. The value is an **opaque prose label** (invariant (a)): the engine stores it in `derivation.rule` and **never** interprets it as an executable rule — it is a human/tool annotation of *why* the derivation holds, with no standing-rule semantics. Materialization honors the CNL omit-only cardinality (§13.4): a non-empty string materializes the present `derivation.rule` `string`; the empty `""` materializes it as **ABSENT** — so CQL reaches the one canonical CNL spelling for an unstated rule and emits only a `string` (or ABSENT), **never** a `sym(…)`, which the authoritative CNL field (CNL §11.4, the `derivation` sub-block, where line 1262 states a bare `sym(…)` in a string slot is rejected) rejects with `CNL-SCHEMA-TYPE`.

The produced `status:` is **mandatory** and MUST name one of the **reviewing** states `submitted` / `waiting_room` / `proposed` (invariant (c)). A non-reviewing produced `status:` splits into two defined rejections by the **same** codes used for `assert` / `with new` (§9.2, §10.3), so the terminal/derived case is named identically across all three new-record statements:

- A produced `status: canonical` is a `governance.curation_gate` error (§17) — and, unlike the `assert` / `with new` curation gate (which rejects `canonical` only at a **governed** or **strict** base, §9.2), the `produce` curation gate raises `governance.curation_gate` at **every** conformance level **including `core`**, because a derived record must never enter `canonical`/`effective`.
- A produced `status:` naming a **terminal/derived** state — `superseded`, `rejected`, or `retracted` — is a `governance.illegal_entry_state` error (§17.2), the **same** structural code fired for an `assert` and an inline `with new` successor (§9.2, §10.3) at **any** conformance level including `core` (a terminal/derived state has no withdrawal event and no predecessor at insertion). It is distinct from `curation_gate` (which here governs only the accepted state `canonical`).

There is no default and no flooring to a pending state — the author writes a pending state explicitly or the statement is rejected.

### 13.8 The `derive` AST and the stored `derivation.query`

A `derive` maps to the §16.1 AST node:

```
{ "statement": "derive",
  "source": { "bind": [ … ], "traverse": [ … ], "filter": <condition> | absent },
  "produce": [ { "id": <produce-id-template>, "status_state": "submitted", "core": { … } }, … ],
  "rule": <string> | absent,
  "into": "@base:id" }
```

The `produce` array is in document order (case 3 of §16.2); each produced `core` carries the engine-materialized provenance fields at execution (§13.4), which are **not** author-written in the AST and a record AST that supplies any of them is a defined rejection (§17). `rule` is the `using rule "…"` **string**: a non-empty `using rule "…"` stores the string; the empty `using rule ""` stores `absent` (the omit-only canonical form, §13.4, §13.7). `into` is required.

**The stored `derivation.query`.** When a `derive` executes, every produced record carries `core.provenance.derivation.query` set to the **canonical text** of the derive statement — `print(canonicalize(parse(<this derive statement>)))` (§16.4) — with **one** defined transformation: the `into` clause is **canonically omitted**. The live statement always carries `into` (required on every mutation); the stored copy is the live AST **minus** `into`, so the archived statement is structurally **non-executable** (a re-parsed `derivation.query` is inert, identity-only provenance and MUST NOT be executed). Inside the stored query the `{<path>}` slots, the produce-id slots, and the source-bound variables are retained **unresolved** (the §13.5 value-resolution applies only to live produced `core`, never to the stored query text), the inner path of each slot is itself canonicalized (§6.2), and `now` / `today` are preserved as barewords (the template is unresolved). `derivation.query` is engine-materialized and author-forbidden; it is present iff the record was produced by a CQL `derive` (cardinality 0..1; its absence on other `method: derived` records is canonical). The round-trip identity `parse(print(A)) == A` holds for the **live** statement (with `into`); the stored copy is the documented exception (§16.4).

**Stored-query size ceiling.** The materialized `core.provenance.derivation.query` — the canonical derive text after the `into`-omission transform — MUST be at most **4096** NFC bytes, the **same** ceiling CNL enforces on every embedded `cql-payload` (`CNL-LIMIT-CQL-PAYLOAD-OVERSIZE`, CNL §11.5 / §15.6.1). A `derive` whose stored `derivation.query` would exceed 4096 NFC bytes is **rejected at CQL build time**, before it can mint a record CNL cannot store, with `limit_exceeded.derivation_query_size` (§17.3). This guarantees every record a conformant CQL `derive` produces is CNL-storable. A genuinely large derivation is routed through the external compaction codec (§1.3, §13.5), not stored inline.

### 13.9 Negative examples (each a defined rejection, §17)

```
# governance.curation_gate — a produced record may not enter canonical (it must be pending)
derive
  source
    match relation as r
  end source
  produce @fact:x-{r.id}
    status: canonical
    kind: sym(fact)
    assertion: "…"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
```

```
# syntax.unexpected_token — the source block carries no view clause (effective-view-only, invariant (b))
derive
  source
    match relation as r
    view all
  end source
  produce @fact:x-{r.id}
    status: submitted
    kind: sym(fact)
    assertion: "…"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
```

```
# syntax.produce_id_no_slot — a slotless, fully-static produced id (the produce-id MUST carry ≥1 {path} slot, §13.5)
# Fired by a static post-parse check independent of source cardinality (0-row, 1-row, and multi-row alike),
# distinct from duplicate.produce_id_collision (which requires two source rows resolving to one id, §13.6).
derive
  source
    match relation as r
  end source
  produce @fact:static-id
    status: submitted
    kind: sym(fact)
    assertion: "…"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
```

```
# type.interpolation_type — interpolating a non-scalar (a whole record) into produced text
assertion: "{r}"
```

```
# syntax.template_outside_derive — interpolation outside a produce body (this is an assert, not a derive)
assert @fact:x
  status: proposed
  kind: sym(fact)
  assertion: "{f.core.content.subject_ref}"
  into @base:freddy-memory
end assert
```

```
# governance.author_forbidden_field — author-supplied engine-materialized derivation.rule
produce @fact:x-{r.id}
  status: submitted
  kind: sym(fact)
  assertion: "…"
  provenance
    derivation
      rule: "hand-set rule"
    end derivation
  end provenance
end produce
```

Each rejection names its single §17 code. The `template_outside_derive` (syntax) versus `self_out_of_scope` (binding) precedence for a stray `{self…}` slot is fixed by the §17 ordering `syntax < binding`: a `{` outside a produce body fires `template_outside_derive` first.

---

## 14. Statement: `validate` / `check`

`validate` runs integrity and conformance **checks** over a base (or a context) and returns a diagnostics list. It is **read-only** — it observes and reports, it never mutates — and is therefore available to a processor at any conformance level (`read_only`, `mutating`, or `reasoning`, §2.1), and it is the one governed statement a sandboxed evaluator MAY run, because it writes nothing. A `validate` body is a non-empty sequence of **built-in checks** (§14.2) drawn from a closed menu, and **custom `check rule`s** (§14.3) that bind each record to the host keyword `self` and assert a boolean condition, all evaluated at a declared **data-conformance strictness** `at conformance <core|governed|strict>` (§14.1).

A note on the two conformance vocabularies, placed adjacently so they are never conflated: a **processor** declares one of `{ read_only, mutating, reasoning }` (which CQL statements it may execute, §2.1); a **base/record** is validated at one of the **data**-conformance levels `{ core, governed, strict }` (how strict the checks are, reusing the CNL data-conformance levels, CNL §2.1). The `validate` strictness selector names a **data** level. There is **no** `level` keyword in CQL/1.1 (it is deleted); the selector is `at conformance …`.

### 14.1 Surface and the strictness selector

The grammar is §20.9:

```ebnf
validate      = "validate" , ws , reference , nl ,
                conformance-clause ,
                check , { check } ,
                end-stmt("validate") ;
conformance-clause = "at" , ws , "conformance" , ws , conformance-val , nl ;
conformance-val = "core" | "governed" | "strict" ;
check         = builtin-check | rule-check ;
```

The target is a `@base:<id>` reference (the base to validate). The `at conformance <core|governed|strict>` clause is **mandatory** (nothing optional); a value outside the closed menu is a `syntax.unexpected_token` at the enum slot (§17). The body is one-or-more `check`s; a `validate` with zero checks does not parse (`check , { check }` requires at least one). A worked `validate` with built-in checks:

```
validate @base:freddy-memory
  at conformance strict
  check schema
  check references
  check contradictions
  check supersession
  check temporal
  check seals
end validate
```

The statement is closed by `end validate`. The check list order is parser-inert for the verdict (each check is independent) but is stored in document order in the AST (case 3 of §16.2); diagnostics are emitted in the byte-deterministic total order of §14.3 — ascending lexicographic `(record-id, field-path, code)` — for a fixed input (§17.4).

The strictness selector scopes how strict the `schema` and `references` checks are, matching the CNL data-conformance levels (CNL §2.1): at `strict`, an unresolved cross-base reference is a rejection and every schema constraint is enforced; at `governed`, an unresolved cross-base reference is a warning and the governance matrix (the `reject`/`retract` cause/origin rules, supersession well-formedness) is enforced; at `core`, only structural well-formedness is enforced. The accept/reject partition at each level is total and identical across processors (CNL §2.1, §12.6).

### 14.2 Built-in checks (the closed menu)

A built-in check names **one** closed builtin (§20.9):

```ebnf
builtin-check = "check" , ws , builtin-name , nl ;
builtin-name  = "schema" | "references" | "contradictions"
              | "supersession" | "temporal" | "seals" ;
```

A `builtin-name` outside this closed set is a `syntax.unexpected_token` (§17). The six built-in checks each name the **diagnostic code(s)** they surface. These are **base-integrity** diagnostics about already-stored CNL data, **not** input-malformation rejections of query text — so their codes are **not** §17.2 codes (which §17 declares to be exclusively input-malformation query-text rejections). A built-in check yields the **existing** code for the specific violation, drawn from the catalog appropriate to the finding: the **CNL §16 integrity catalog** for every base-data condition, plus the **one** CQL-side base-integrity code `governance.contradiction` (§17.2) for the `contradictions` check (CNL has no such code — a CNL base is not invalid for two contradictory canonical facts, so CQL adds this one validate-only code). The six built-in checks:

| `check` | Detects | Diagnostic code(s) |
|---|---|---|
| `schema` | Records violating their bound Composition (required fields, types, enums, `min`/`max`, `pattern`, relation cardinality) and base-kind content shape (CNL §15.7). | the `CNL-SCHEMA-*` code of the specific violation (schema class, CNL §16) |
| `references` | Dangling Canon-kind references (a `@ns:id` with no target in scope). Origin namespaces (`trace`, `source`, `agent`, `tool`, `external`) are exempt (CNL §6.2). | `CNL-REFERENCE-DANGLING` / `CNL-REFERENCE-UNRESOLVED-BASE` (reference class, CNL §16; severity scoped by the §14.1 strictness selector) |
| `contradictions` | Two records whose `f.kind` equals `sym(fact)` (the universal `f.kind` accessor, §6.2 — scoped to the **base `fact` kind**, not merely "any record populating `core.content.predicate`"; a bound Composition kind MAY legally declare its own `predicate` content field, since `predicate` is not a CNL-reserved field name, CNL §15.4) in the `effective` view (§6.4) whose **subject** content is data-equal under §16.2 canonical-JSON equality (the populated one of `subject_ref` / `subject_text` — a ref-vs-text subject mismatch is different subjects, never a contradiction), whose `predicate` is equal, but whose **object** content (the single populated one of `object_ref` / `object_text` / `object_value`, CNL §9.3) is **not** data-equal under §16.2, with overlapping valid-time (the interval-overlap predicate of §6.5). Two records populating **different** object split-keys are by construction not data-equal and ARE flagged (e.g. `object_ref: @entity:teal` vs `object_text: "teal"`); `object_ref` is compared under the CNL §13.4 rule 7 canonical reference identity (self-base normalized to `@ns:id` per CNL §6.1, cross-base preserved as `@base::ns:id`). A record whose object slot is `none`/absent is **excluded** from pairing and is never counted as "different" against a present value. | `governance.contradiction` (§17.2; the one CQL-side base-integrity code, validate-only) |
| `supersession` | Supersession cycles; a record marked `superseded` whose `superseded_by` is absent or dangling (orphan supersession); a successor whose `supersedes` target is missing; a **fork** (a record targeted by two or more distinct **canonical** superseders, i.e. a predecessor carrying more than one `canonical` `superseded_by` link, §10.6 / CNL §12.4.3); **self-supersession** (a record superseding itself, §10.6). | `CNL-GOVERNANCE-SUPERSEDE-CYCLE` (cycle/self), `CNL-GOVERNANCE-TRANSITION-ORIGIN` (fork), `CNL-REFERENCE-DANGLING` (orphan / missing target) — CNL §16 |
| `temporal` | `valid_to` **strictly before** `valid_from` (the interval-inversion check), and the episode-event inversion `occurred_until` **strictly before** `occurred_at` (CNL §10) — the **only** temporal-interval inversions. There is **no** `recorded_at` monotonicity check: CNL imposes no predecessor/successor `recorded_at` ordering (CNL §10 — `recorded_at` is optional, author-supplied-or-ABSENT, and a `supersedes` link places no obligation on it), and the transaction-time **end** of a record is `status.superseded_at`, checked by `supersession`, not by `temporal`. | `CNL-TEMPORAL-INTERVAL` (temporal class, CNL §16) |
| `seals` | Records whose `seal` does not match a recomputed digest of `core` (CNL §13.1); bad signatures where present. | `CNL-INTEGRITY-SEAL-MISMATCH` / `CNL-INTEGRITY-SEAL-FORM` (integrity class, CNL §16) |

The `supersession` check detects the mutation-time supersession invariants of §10.6 — **self-supersession**, **duplicate predecessors**, **already-superseded predecessor**, **fork**, and **cycle** — **plus** the two validate-time stored-graph degeneracies that are not §10.6 members: **orphans** (a record marked `superseded` whose `superseded_by` is absent or dangling) and **missing successor→predecessor targets** (a successor whose `supersedes` target is absent). So the supersession-graph invariants are validatable as well as enforced at mutation time. (The first set is the §10.6 mutation-time rejection set; orphans and missing targets are stored-state conditions surfaced only here, not §10.6 cases.) All built-in checks read the base's explicit, materialized state (governance state is always present, §6.4); none infers state.

### 14.3 Custom `check rule`s

A custom check embeds a boolean condition over each record bound to the host keyword `self`, mirroring a CNL Composition constraint (CNL §15.6). The grammar is §20.9:

```ebnf
rule-check    = "check" , ws , "rule" , ws , sym-lit , nl ,
                "match" , ws , kind-selector-single , ws , bind-self , nl ,
                [ "where" , ws , condition-seq , nl ] ,
                "assert_that" , ws , condition-seq , nl ,
                "message" , ws , string , nl ,
                "severity" , ws , severity-val , nl ,
                end-stmt("check") ;
kind-selector-single = symbol-token ;
bind-self     = "as" , ws , "self" ;
severity-val  = "error" | "warning" ;
```

The `check rule` is named by a `sym(…)` label; it selects records of one kind (`match <kind> as self`) and asserts a boolean condition (`assert_that`) that MUST hold for a passing record, optionally narrowed by a `where` precondition. A worked custom check:

```
validate @base:freddy-memory
  at conformance governed
  check rule sym(high_confidence_residence)
    match fact as self
    where self.core.content.predicate equals sym(resides_in)
    assert_that self.core.confidence at_least dec(0.8)
    message "Residence facts should be high-confidence."
    severity warning
  end check
end validate
```

The check `match`es every `fact`, binds each to `self`, restricts to residence facts via `where`, asserts a confidence floor via `assert_that`, and reports a `warning` with a message on each failing record. The statement is closed by `end check` (and the enclosing `validate` by `end validate`).

Semantics and the surface rules:

- **`self` is a host binding, not a variable.** The `match <kind> as self` clause binds the host keyword `self` via the dedicated `bind-self` terminal (`as self`), **not** a user variable rebinding (§5.4). `self` is reserved; it MUST NOT be used as a variable, alias, or map key, and a CQL statement MUST NOT rebind it. Using `self` **outside** a CNL Composition `check:` condition or a `validate check rule` body is a `binding.self_out_of_scope` error (§17); inside a `check rule` it is the per-record bound variable, addressed by fully-qualified paths (`self.core.content.predicate`, `self.core.confidence`, §6.2) — exactly the same fully-qualified surface a CNL Composition `check:` uses (CNL §15.6).
- **`where` and `assert_that` are single-line `condition-seq`s.** Each is the single §7 expression language (paths, named comparators, labeled-end boolean groups), written inline with **no** block closer of its own (the closer rule applies to blocks, not to these inline conditions, §7.3). Sibling conditions in a `where` or `assert_that` are AND-ed (§7.5), the same implied-`all` rule as a `filter`. `where` selects which records the rule applies to (an omitted `where` applies the rule to every record of the named kind); `assert_that` is the condition that MUST hold for a passing record.
- **`message` and `severity` are mandatory.** `message` (REQUIRED, a string) is the human-readable diagnostic text. `severity` (REQUIRED, `error` or `warning`) is the diagnostic severity — there is **no** default (the `(error default | warning)` relaxation is removed — nothing is optional); the author always writes it. A `severity` outside `{ error, warning }` is a `syntax.unexpected_token` (§17).

A diagnostic carries the **structured shape** `{ code, class, location, offending_token, expected_set, message }`, where `location` names the failing `@ns:id` plus field path and `message` is the rule's `message` (for a custom rule) or the built-in's standard text. The `code` / `class` are drawn from the catalog **appropriate to the finding**, not from §17.2 (whose codes are exclusively input-malformation query-text rejections — a `validate` diagnostic about already-stored base data is a separate **base-integrity** diagnostic family):

- a **built-in** base-data finding → the **CNL §16** integrity code for the specific violation, per the §14.2 code column (`CNL-SCHEMA-*`, `CNL-REFERENCE-*`, `CNL-GOVERNANCE-*`, `CNL-TEMPORAL-INTERVAL`, `CNL-INTEGRITY-SEAL-*`);
- the **`contradictions`** built-in → the one CQL-side base-integrity code `governance.contradiction` (§17.2);
- a **custom `check rule`** → `CNL-SCHEMA-RULE` (a Composition-rule violation, CNL §16), with the rule's authored `message` and `severity`.

**The total diagnostic order.** The diagnostics list is emitted in a **byte-deterministic, total** order over the mixed CNL/CQL code family. The §17.1 precedence chain is **not** used to order validate diagnostics: that chain ranks only the eleven CQL **input-malformation** classes (lex < syntax < … < version) and assigns **no** rank to the CNL §16 integrity codes (`CNL-SCHEMA-*`, `CNL-REFERENCE-*`, `CNL-GOVERNANCE-*`, `CNL-TEMPORAL-INTERVAL`, `CNL-INTEGRITY-SEAL-*`, `CNL-SCHEMA-RULE`) that make up almost every check finding — so it cannot order the dominant case. Instead, diagnostics are ordered by **ascending lexicographic order of the triple `(record-id, field-path, code)`** — the `location`'s `@ns:id` (compared under the CNL §13.4 rule 7 canonical reference identity — self-base normalized to `@ns:id` per CNL §6.1, cross-base preserved as `@base::ns:id`), then the `location`'s field path, then the diagnostic `code` string — with the §15.2 canonical-serialization tie-break as a guaranteed-total final fallback for any residual ties (e.g. two findings at the same location and code). This rule is **total** over every diagnostic class the list can contain (schema, reference, governance, temporal, integrity, custom-rule, and the lone CQL-side `governance.contradiction`), so two processors reading only this specification emit the diagnostics in the identical order (§15.1, §17.4).

`validate` returns the diagnostics list (empty if the base is clean). A `warning`-severity diagnostic does not fail the validation as a whole; an `error`-severity diagnostic does — but `validate` always returns the **full** list (it does not stop at the first error), so a model sees every problem at once.

### 14.4 The `validate` AST

A `validate` maps to the §16.1 AST node:

```
{ "statement": "validate",
  "target": "@base:id",
  "conformance": "strict",
  "checks": [ "schema", "references", …,
              { "rule": "…", "kind": "fact", "where": <condition> | absent,
                "assert_that": <condition>, "message": "…", "severity": "error" | "warning" } ] }
```

`conformance` is the required data-conformance level. A built-in check is a string from the closed menu; a custom `check rule` is an object whose `severity` is mandatory and whose bound variable is the host keyword `self` (not stored as a user var). The `checks` array is in document order (case 3 of §16.2). The `where` / `assert_that` conditions are stored as the §16.1 condition AST (a single comparison, or an `all`/`any`/`not` group with sorted commutative children, §7.3.1). Because `validate` is read-only, its AST carries **no** `into` clause (there is no write base). The AST is serialized under the CLC JSON-C14N rules (§16.2); two `validate` statements that mean the same thing have byte-identical ASTs.

### 14.5 Negative examples (each a defined rejection, §17)

```
# syntax.unexpected_token — the deleted `level` keyword (use `at conformance <…>`)
validate @base:freddy-memory
  at level strict
  check schema
end validate
```

```
# syntax.unexpected_token — severity outside the closed { error, warning } menu
validate @base:freddy-memory
  at conformance strict
  check rule sym(r)
    match fact as self
    assert_that self.core.confidence at_least dec(0.8)
    message "…"
    severity critical
  end check
end validate
```

```
# syntax (missing severity) — severity is mandatory, never defaulted
validate @base:freddy-memory
  at conformance strict
  check rule sym(r)
    match fact as self
    assert_that self.core.confidence at_least dec(0.8)
    message "…"
  end check
end validate
```

```
# binding.self_out_of_scope — `self` used outside a check rule / CNL check: condition
read
  match fact as self
end read
```

```
# POSITIVE (contrast) — `self` IS the legal bound variable inside a check rule
validate @base:freddy-memory
  at conformance strict
  check rule sym(r)
    match fact as self
    where self.core.confidence at_least dec(0.5)
    assert_that self.core.confidence at_least dec(0.8)
    message "…"
    severity error
  end check
end validate
```

The first four name their single §17 code; the fifth is the positive contrast — a well-formed `check rule` in which `self` is the legal host-bound variable, shown so the boundary is unambiguous. The binding errors fire only when `self` appears outside a `check rule` / CNL `check:` body (`binding.self_out_of_scope`), or when a CQL statement tries to rebind `self` or use it as a user alias or map key (`binding.reserved_word_identifier`, §5.4). There is no free-text-only diagnostic and no silent acceptance.

---

## 15. Results model

A CQL statement produces a **result**: the data a `read` returns, the summary a mutation produces, or the diagnostics a `validate` produces. This section fixes the four result shapes (§15.1), the **total result ordering** that makes every row sequence byte-deterministic (§15.2), and the determinism envelope that ties a result's bytes to a fixed evaluation input (§15.3). The result is the canonical form of the **data a query returns**; the canonical form of the **query itself** is the AST (§16), a distinct artifact (§16.3). The whole-module execution model that governs ordering, atomicity, and read-your-writes across statements is §4.7; this section governs the *ordering within a single statement's result* and is consistent with §4.7.

### 15.1 The four result shapes

A statement produces exactly one of four result shapes, fixed by the statement kind and (for `read`) by its `return` clause (§8.6). Each shape has a total, defined value — there is no undefined, implementation-defined, or "tool's discretion" result.

- **A table result** is produced by a `read` whose `return` carries an item list (`return <operand> as <alias> … end return`, §8.6). It is an **ordered** list of rows; each row is a map from each item's mandatory unique `as` alias to that item's value. Column membership is exactly the `return` item aliases; column order in any tabular rendering follows the `return` item order (document order, §16.2 case 3). Each value carries its CLC type: a returned `f.core.confidence` is a `dec`, a returned `f.id` is a reference, a returned `count(f)` is an `int`. The canonical serialization of a table result is the CLC canonical-JSON projection (§3.0, CNL §13.4) of a JSON array of row objects (aliases as keys, each value in its §16.1 / CNL §13.4-rule-4 projected form). A `return distinct` table removes duplicate rows under CLC canonical-JSON row equality (§3.0) before ordering.

- **A canon / json / yaml result** is produced by a `read` whose `return` names a shape (`return as canon` / `as json` / `as yaml`, §8.6) — and a bare `read` with no `return` clause normalizes to `return as canon` (§16.1). It is a **lossless emission of the matched primary records** in the requested CNL projection: `as canon` emits the CNL Canonical CNL Text Form (CNL §13.5), `as json` the CNL canonical JSON (CNL §13.4), `as yaml` the CNL pinned YAML projection (CNL §14.3). Each re-imports into a Canonbase without semantic loss (CNL §14); the round-trip through `read … return as canon` and re-import is the identity on the selected records, modulo the view/time filter that selected them (§16.3).

- **An aggregate result** is a table result whose rows are the `group by` partitions — one row per partition, or exactly **one** row when there is no `group by` (the whole result set is one group, §8.5). It is the table shape; the §15.2 ordering and the §15.1 table serialization apply unchanged. An empty input over a no-`group by` aggregate still yields exactly one row carrying each aggregate's defined empty-group value (§7.4.2): `count → int(0)`, `avg → none`, `collect → []`, and so on — never zero rows and never an error.

- **A mutation result** is produced by `assert`, `supersede`, `transition`, `reject`, `retract`, or `derive`. It is a **summary**: the affected record `@ns:id`(s), each affected record's resulting `status.state`, and any newly created `@ns:id`(s) (a `supersede with new` successor, every `derive` `produce` row). A processor that is asked to return the new or affected records emits them `as canon` (the canon shape above) on request; the summary itself is a table result whose rows are the affected records, ordered by §15.2.

- **A validate result** is produced by `validate`. It is the **diagnostics list**: an ordered list of the §17 structured diagnostics raised by the built-in and custom checks, each carrying its `{ code, class, location, offending_token, expected_set, message }` payload (§17.2). The list is ordered by the **validate diagnostic order of §14.3** — ascending lexicographic over the triple `(record-id, field-path, code)`, with the §15.2 canonical-serialization tie-break as the guaranteed-total final fallback. The §17.1 precedence chain orders **only** CQL input-malformation classes and is **NOT** used to order validate findings (§14.3), because it assigns **no** rank to the CNL §16 integrity codes (`CNL-SCHEMA-*`, `CNL-REFERENCE-*`, `CNL-GOVERNANCE-*`, `CNL-TEMPORAL-INTERVAL`, `CNL-INTEGRITY-SEAL-*`, `CNL-SCHEMA-RULE`) that dominate the list. Two processors reading only this specification emit the diagnostics in the identical order (§14.3, §17.4). An empty diagnostics list (`[]`) is the defined "all checks passed" result (CNL §8.5 PRESENT-empty distinction), never an absent result.

### 15.2 Total result ordering

Result rows are ordered by a **total, deterministic rule**, so a result's row sequence — and therefore its serialized bytes and its seal — is uniquely determined. `order by` is **not** mandatory: a `read` with no `order by`, or an `order by` whose keys do not totally order the rows, still produces one defined order, because the rule supplies a total tie-break. The rule, applied uniformly across the table, aggregate, canon, and validate shapes (§15.1):

1. **Explicit keys first.** When `order by` is present, rows are ordered by its keys in their authored order (the first key is the primary sort, each subsequent key breaks ties of the preceding ones), each key `ascending` or `descending` as written (§8.4). An `order by` key is a path or a function-call (§20.4), and its comparison is the CLC ordered comparison for `int`/`dec`/`date`/`ts`/`dur` (§7.2, §16.2) — strings are **not** ordered by an `order by` over an ordered comparator; a string sort key is ordered by the tie-break of rule 2 (ascending code-point order over the NFC scalar values), the **only** string-ordering path in CQL (§7.4.5).

   **A `none`-resolving order-by key** (a row whose key navigates into a missing optional field, §6.2, or whose aggregate is `none` over an empty or all-`none` group, §7.4.2) is **never** an error: an `order by` key is **not** a comparator atom, so the §7.5 `none`-operand rule does not apply to it. Such a key sorts in **one** defined position — **after** every present value under `ascending` and **before** every present value under `descending` (`none` is the maximal/last position). Ties among multiple `none` keys on that key fall through to the **next** authored key, and then to the rule-2 lexicographic tie-break. This makes each per-key comparator a true **total order** (each `none` is placed deterministically relative to every present value), preserving transitivity and the §15.3 byte-determinism / seal guarantee.

2. **Lexicographic tie-break always.** Rows not totally ordered by rule 1 (including every row when `order by` is absent) are tie-broken by the **lexicographic order of each row's canonical serialization** — the ascending CLC code-point order (§3.0, CNL §13.4 rule 0 NFC) over the canonical-JSON bytes (§16.2) of the row. This tie-break is total (two distinct rows have distinct canonical bytes, or are the same row removed by `distinct`), so the row sequence is fully determined with **no** "stable order is at the processor's discretion" residue.

This total order is the **single** ordering authority the rest of the specification relies on: the `collect(…)` aggregate serializes its element list in this same ascending order over each element's canonical serialization (§7.4.2, §16.2 case 1); the string sort order reached via `order by` is this tie-break's ascending NFC code-point order (§7.4.5); and the diagnostics list orders its post-precedence ties by it (§15.1). There is exactly one such order, defined once here, referenced everywhere.

The order is applied **after** `view`, the time-travel filter, `filter`, `group by`, `having`, and `distinct` have selected and shaped the rows, and **before** `limit` / `offset` truncate them — so `limit int(20)` takes the first twenty rows of the **total** order, deterministically, regardless of the order rows were visited during evaluation.

### 15.3 The determinism envelope

A result is **byte-deterministic** within a fixed evaluation input. For a fixed tuple of:

- the **canonical statement text** (§16.4),
- the **base snapshot** (the loaded base set's bytes at execution),
- the **parameter map** (§5.3) bound to the statement's `$params`,
- the **evaluation instant `E`** (§6.6, the pinned `%at ts(<utc>)` or the host-supplied instant), and
- the **configured-limit set** (§17.3, the host's resource ceilings),

the result bytes, the result seal (the CLC canonical-JSON seal of the result, §3.0), and the statement's diagnostics (§17.4) are **uniquely determined** — two conformant processors reading only this specification produce byte-identical results. Determinism is scoped to this tuple: changing `E`, the parameter map, the base snapshot, or the limit set MAY change the result, but for any fixed tuple the result is one value. `E` is what removes the only otherwise-nondeterministic input (a wall-clock read): no result, ordering, or diagnostic ever reads an ambient clock (§6.6, CNL §6.5). The configured-limit set is part of the envelope because exhausting a limit is a defined `limit_exceeded` diagnostic (§17.3), not a silent truncation — so a result that completes and a result that hits a ceiling are both defined, and which one occurs is fixed by the tuple.

## 16. The lossless query AST and canonical serialization

Every CQL statement maps to a JSON **abstract syntax tree** (AST), and the AST has exactly **one** canonical byte-serialization (§16.2). This is CQL's second lossless round-trip (the first is result export, §15): a query is itself portable, diffable, machine-generated, and tool-independent. This section fixes the AST object model (§16.1), the canonical AST serialization and the three array-ordering regimes (§16.2), the AST-vs-result-export relationship (§16.3), and the canonical CQL **text** printer that renders an AST back to one canonical surface string (§16.4).

The substrate is the CLC. The AST is serialized under the **same** CNL §13.4 canonical-JSON (JSON-C14N) rules CQL consumes from the Common Lexical Core (§3.0): UTF-8 without BOM, LF line separators, NFC normalization, strictly ascending NFC code-point object-key order, the `"int:N"` / `"dec:D"` tagged-string number projection, the temporal projection, and the reference projection. CQL defines **no** second canonicalization; §16.2 references the CLC rules and adds only the CQL-specific array-ordering regimes and the one stated round-trip exception (§16.4, the stored `derivation.query`).

### 16.1 The AST object model

A module's AST is a single root object. Each statement is one object whose `statement` field names its kind. Paths are stored fully-qualified (§6.2), connectives are explicit (§7.3), literals are stored in their CLC-projected JSON form (§3.0, CNL §13.4 rule 4), and no surface-only sugar survives — so two surface queries that mean the same thing have **byte-identical** ASTs.

**Module root.**

```
{ "cql_version": "1.1",
  "evaluation_instant": <ts-json or absent>,    # the pinned E (§6.6); present iff the module is time-bearing (§4.6)
  "statements": [ <statement>, … ] }
```

`evaluation_instant` is the module's single `E` (§6.6, §4.6), carried **only** at the root: each statement sub-AST is `E`-independent (a `now`/`today` is stored as its own symbolic token and `age(t)` as a function call), so a statement's text → AST → text round-trip is the identity for **any** `E`, and only result/seal reproducibility is `E`-relative (§4.6, §15).

**Literals (CLC projection, §3.0, CNL §13.4 rule 4–8).** A scalar constructor maps to its typed JSON: `int(N)` → `"int:N"`; `dec(D)` → `"dec:D"`; `bool(true)`/`bool(false)` → `true`/`false`; `date(d)` → the canonical date string; `ts(t)` → the canonical UTC timestamp string; `dur(d)` → the canonical ISO-8601 duration string; `sym(s)` → the symbol string; a double-quoted string → its JSON string (with the CNL §13.4 rule-5 tag-escape); `none` → `null`; a reference → `"@base::ns:id"` (canonical projection); a list → a JSON array; an inline map → a JSON object (CNL §13.4 rule 9). The reserved barewords `now` / `today` map to `{ "instant": "now" }` / `{ "instant": "today" }` (symbolic, never resolved in the AST, §6.6).

**Path, parameter, operand.**

```
path           → { "path": [ "f", "core", "content", "subject_ref" ] }   # always fully-qualified (§6.2)
parameter      → { "param": "subject" }
bound-var      → { "var": "p" }                                          # a bare binding variable, §7.4/§8.5
function-call  → { "fn": "count", "args": [ <operand>, … ] }
reference      → "@base::ns:id"                                          # canonical projection, distinct from a literal
```

**Comparison and boolean group.** A comparison stores its comparator, its left operand (always a `path` / `fn` / `param`, §7.1), and — for binary and list comparators — its right operand; unary comparators omit the right:

```
comparison (binary) → { "cmp": "equals", "left": <left-operand>, "right": <operand> }
comparison (unary)  → { "cmp": "is_none", "left": <left-operand> }
comparison (list)   → { "cmp": "in", "left": <left-operand>, "right": <list-operand> }
group  (all|any)    → { "bool": "all", "of": [ <condition>, … ] }     # children in §16.2 sorted order
not-group           → { "bool": "not", "of": [ <condition> ] }        # exactly one child
```

A multi-condition sibling body that is not an explicit group normalizes to `{ "bool": "all", "of": [ … ] }` (the §7.5 implied AND); a single-condition body normalizes to that one condition with **no** wrapping `all`. There is **no** surface discriminator on a group node (no inline-vs-block tag), and there is **no** `none`-group node (NOR is `not` over `any`, §7.3).

**`read`.**

```
{ "statement": "read",
  "from": [ "@base:id", … ],               # required; ≥1 base ref
  "bind": [ { "bind": "match", "kinds": [ "fact" ], "var": "f" }, … ],   # ≥1 (match or start)
  "start": { "bind": "start", "seeds": [ "@entity:x", … ], "var": "s" } | absent,   # 0..1
  "traverse": [ { "type": "works_on", "direction": "outgoing", "edge": "e" | absent, "to": "p" }, … ],
  "filter": <condition> | absent,
  "view": "effective",                     # always present (omitted normalizes to "effective", §6.4)
  "valid_at": <instant-ast>,               # always present (omitted normalizes to the symbolic {"instant":"now"}, §6.5)
  "recorded_at": <instant-ast>,            # always present (omitted normalizes to the symbolic {"instant":"now"}, §6.5)
  "group_by": [ <path>, … ] | absent,
  "having": <condition> | absent,
  "order_by": [ { "key": <path-or-fn>, "dir": "ascending" }, … ] | absent,
  "limit": <int-or-param> | absent,
  "offset": <int-or-param> | absent,
  "return": <return-ast> }                 # always present (omitted normalizes to canon shape, §8.6)
```

The `view`, `valid_at`, `recorded_at`, and `return` fields are **always present** in the AST: an omitted surface clause normalizes to its **symbolic** materialized form (explicit `view effective`; `valid_at`/`recorded_at` to the symbolic node `{ "instant": "now" }`, **not** to an `E`-resolved concrete `ts`; the `as canon` return shape), so omitted and explicit surfaces are byte-identical ASTs, omission carries no inferred meaning, and the statement sub-AST stays `E`-independent (the `{ "instant": "now" }` token is resolved to `E` only at evaluation, §6.6) so `parse(print(A)) == A` holds for any `E`. An instant AST is a `date`/`ts` JSON string, a `{ "instant": "now"|"today" }` symbolic node, or a `{ "param": "…" }`.

**`return`.**

```
table   → { "shape": "table", "distinct": false, "items": [ { "expr": <operand>, "as": "city" }, … ] }
canon   → { "shape": "canon" }            # (or "json" / "yaml"); takes no item list
```

Every table item carries a mandatory unique `as` alias; aliases are unique within a `return` block.

**`assert`.**

```
{ "statement": "assert",
  "id": "@fact:x",
  "status_state": "submitted" | … ,        # required: one of the lifecycle states
  "core": { … },                            # CNL core object (constructor-projected literals)
  "into": "@base:id" }                      # required on every mutation
```

**`supersede`.**

```
{ "statement": "supersede",
  "supersedes": [ "@fact:a", … ],           # ≥1; no duplicates, no self
  "successor": "@fact:s" | { "id": "@fact:s", "status_state": "proposed", "core": { … } },   # existing ref OR inline (with new); the inline form carries its mandatory entry state (§10.3, §10.7) — "proposed" is illustrative
  "by": "@agent:x",
  "at": <instant-ast>,
  "reason": "…" | absent,
  "into": "@base:id" }                      # required
```

**`transition` / `reject` / `retract`.** Each is its own statement keyword; the keyword is the machine-visible discriminator. `reject` and `retract` canonicalize to **distinct** nodes — `reject` → `to: rejected` / `cause: not_accepted`; `retract` → `to: retracted` / `cause: erroneous` — **disjoint** (state, cause) pairs over CNL/1.1's closed seven-state set (CNL §12.1), each carrying a stable `cause` field and **no** inert `sugar` tag, so equal-meaning withdrawals canonicalize byte-identically within their keyword and the reject/retract distinction is total, byte-visible in the AST, and machine-checkable:

```
{ "statement": "transition", "target": "@fact:x", "to": "canonical",
  "by": "@agent:x", "at": <instant-ast>, "reason": "…" | absent, "into": "@base:id" }

{ "statement": "reject",  "target": "@fact:x", "to": "rejected", "cause": "not_accepted",
  "by": "@agent:x", "at": <instant-ast>, "reason": "…" | absent, "into": "@base:id" }

{ "statement": "retract", "target": "@fact:x", "to": "retracted", "cause": "erroneous",
  "by": "@agent:x", "at": <instant-ast>, "reason": "…" | absent, "into": "@base:id" }
```

**`derive`.**

```
{ "statement": "derive",
  "source": { "bind": [ … ], "traverse": [ … ], "filter": <condition> | absent },   # ≥1 binding; effective-view only (§13)
  "produce": [ { "id": <produce-id-template>, "core": { … } }, … ],   # ≥1; id carries ≥1 {path} slot (slotless id = syntax.produce_id_no_slot, §13.5)
  "rule": <string> | absent ,               # from `using rule "…"` (CNL string, §13.2): non-empty → the present string; empty `""` → absent (the omit-only CNL cardinality, §13.4)
  "into": "@base:id" }                      # required
```

The produced `core` carries the engine-materialized, author-forbidden provenance fields (`method: derived`, `derivation.from`, `derivation.rule`, `derivation.query`, `provenance.at = E`) per §13; these are **not** author-written and a record AST that supplies any of them is a defined rejection (§17).

**`validate`.**

```
{ "statement": "validate",
  "target": "@base:id",
  "conformance": "strict",                  # required: one of core | governed | strict
  "checks": [ "schema", "references", …,
              { "rule": "…", "kind": "fact", "where": <condition> | absent,
                "assert_that": <condition>, "message": "…", "severity": "error" | "warning" } ] }
```

A built-in check is a string from the closed menu; a custom `check rule` is an object whose `severity` is mandatory and whose bound variable is the host keyword `self` (§5.4), not stored as a user var.

### 16.2 Canonical AST serialization and array ordering

The canonical AST is serialized under the CLC JSON-C14N rules (§3.0, CNL §13.4): UTF-8 without BOM, LF, NFC, strictly ascending NFC code-point **object-key** order, the `"int:N"` / `"dec:D"` number projection, the single temporal form, the reference projection, and the three distinct shapes for ABSENT / `none` / empty-collection. Equality, sealing, deduplication, and content-addressing of an AST are defined over these canonical bytes, **not** over raw author bytes — the same substrate CNL uses (§3.0). CQL adds **no** new key-ordering rule (object keys are always the CLC's ascending NFC order).

**Array ordering — the closed three-case rule.** Object keys are always sorted (CLC); **array element order** is governed by the producing construct, in exactly three cases, decided by array provenance:

1. **A `collect(…)` result array** serializes its elements in ascending **total order** over each element's canonical serialization (the §15 total order), duplicates preserved. This is what makes a `collect` result byte-deterministic regardless of the order rows were visited.
2. **A commutative boolean-group child array** — the `of` array of an `all` or `any` node — serializes its child sub-ASTs sorted by their **canonical-JSON byte sequence** (§7.3.1). A `not` node has exactly one child, so its order is moot. This is what makes two conditions that differ only in author sibling-order produce byte-identical ASTs (§7.3.1).
3. **Every other array** preserves **document order** — the order the elements were authored. This covers `from` base lists, `bind`/`traverse` step lists, `supersedes` lists, `group_by` keys, `order_by` keys, `return` items, `produce` blocks, `checks`, and function-call `args` (where position is meaning-bearing, e.g. `substring(s, start, len)`, `duration_between(a, b)`).

Selection is by the array's producing construct, stated as this closed three-case rule adjacent to the CLC's base object-key rule; a serializer is never ambiguous about which regime applies. Because the only order-bearing arrays (case 3) are exactly the ones whose order carries meaning, and the order-free arrays (cases 1–2) are deterministically sorted, the canonical AST has exactly **one** form per statement meaning.

A model can self-check a generated statement by round-tripping text → AST → canonical AST and comparing bytes against a second generation of the same intent (§16.4).

### 16.3 Result export is lossless and distinct from the AST

The **AST** (§16.1–§16.2) is the canonical form of the **query**; **result export** (§15, §8.6) is the canonical form of the **data the query returns**. They are different artifacts. A `read … return as canon` (or the bare-`read` default `as canon`, §8.6) emits the matched primary records using the CNL text mapping; `as json` / `as yaml` use the CNL canonical-JSON / canonical-YAML projections (CNL §14). Round-tripping a Canonbase through `read … return as canon` and re-importing is the identity on the selected records (modulo the view/time filter that selected them, §15). Neither round-trip affects the other: the query AST is canonical whether or not the result is exported, and the result export is canonical whether or not the query is stored.

### 16.4 Canonical CQL text serialization

There is a total, deterministic printer `print(AST) → bytes` that renders an AST to **one** canonical CQL surface string, and a parser `parse(text) → AST`. The two satisfy, for the **live** statement:

- `parse(print(A)) == A` for every well-formed AST `A`, and
- `print(parse(T)) == T` for every text `T` that is already in canonical form.

The canonical text obeys: UTF-8 without BOM; NFC; LF line separators; clauses in their fixed canonical order (§8.1 for `read`; the production order of §20 for every statement); every materialized default rendered **explicitly** (the resolved `view`, the resolved `valid_at`/`recorded_at`, the explicit `return as canon`, the explicit `using rule "…"` — the empty `using rule ""` when no rule is stated, §13.2 — the required `status:`, the required `into`); every block closed by its labeled `end` (§5.5); every literal in its single constructor-tagged canonical spelling (§3.0); every path fully-qualified (§6.2); no trailing comma and no statement separator; the canonical two-space CCTF indentation applied by the printer and read by no parser (§5). Commutative boolean-group children are emitted in the §16.2 sorted order (§7.3.1). The canonical AST/JSON (§16.2) is the sole equality/seal/dedup substrate; the §16.4 text is the sole authored-surface rendering of that AST — **one** text per AST.

**The one stated round-trip exception: stored `derivation.query`.** When a `derive` statement executes, the produced records carry `core.provenance.derivation.query` set to `print(canonicalize(parse(<this derive statement>)))` — the canonical text of the derive statement — with **one** defined transformation: the `into` clause is **canonically omitted**. The live statement always carries `into` (required on every mutation); the stored provenance copy is the live AST **minus** `into`, by this single stated rule, so the archived statement is structurally **non-executable** (a re-parsed `derivation.query` is inert, identity-only provenance and MUST NOT be executed). The round-trip identity `parse(print(A)) == A` holds for the **live** statement (with `into`); the stored copy is the documented exception. Inside the stored query the `{<path>}` slots, the produce-id slots, and the source-bound variables are retained **unresolved** (value-resolution applies only to live produced `core`, never to the stored query text), the inner path of each slot is itself canonicalized, and `now` / `today` are preserved as barewords (the template is unresolved, §13). Every produced row of a multi-row derive carries the **same** `derivation.query` string (it MUST NOT be hoisted or de-duplicated across rows); per-row identity is recovered from `derivation.from`. `derivation.query` is engine-materialized and author-forbidden (§13, §17); it is present iff the record was produced by a CQL `derive` (cardinality 0..1; its absence on other `method: derived` records is canonical, and the round-trip MUST applies only when it is present).

## 17. Errors, diagnostics, and limits

The CQL error model is **first-class**: a **closed, enumerated catalog** of classes, each with stable string codes, a defined trigger, a structured machine-actionable payload, and a single total reporting precedence (§17.1). Every `MUST` / `MUST NOT` / "is rejected" in this specification **that a CQL input can violate** maps to **exactly one** code, and every rejection path maps to a named code — there is no free-text-only diagnostic and no silent acceptance, drop, or truncation. (The remaining MUSTs are positive processor/host obligations — atomicity, total-order determinism, no-authorization, no ambient I/O, canonical printing, the `read_only` floor — verified by the §19 corpus and the round-trip / atomicity properties, not by a rejection code; §17 codes are exclusively input-malformation rejections.) The class set is **closed and MUST be enumerated**; a conformant processor emits only codes from this catalog. This section also pins the mandatory, configurable resource limits (§17.3) that bound parsing and evaluation.

### 17.1 The closed class set and precedence

There are **eleven** error classes. They are listed here in **ascending precedence order**: when a single input could trigger more than one class, the processor reports the **lowest-precedence applicable class first** (precedence is "report-this-one-first"; lex before syntax before … before version). A processor SHOULD report as many independent problems as it can rather than stopping at the first; a processor that reports only the first diagnostic is still conformant but provides a weaker repair signal, and the precedence-ordered FIRST diagnostic (and its code) is identical either way. When two classes apply to the **same** offending token, this chain fixes which class names it. The chain is:

```
lex  <  syntax  <  reference  <  binding  <  type  <  capability
     <  governance  <  duplicate  <  temporal  <  limit_exceeded  <  version
```

Note that `ambiguous_base` does **not** appear in the chain: it is **removed** — the now-required `from`/`into` clauses delete the single-base elision and its error. Sub-codes that share a class ride at that class's rank (they introduce **no** new precedence rank): `function_type` and `function_domain` and `function_arity` and `comparator_arity` and `comparator_domain` and `none_operand` and `parameter_type` and `parameter_regex` and `value_schema_position` and `interpolation_type` ride at `type`; `multi_base_write` and `self_out_of_scope` and `aggregate_misplaced` and `empty_read_binding` and `having_without_group_by` ride at `binding`; `left_operand_restricted` rides at `syntax`; `evaluation_instant_required` / `evaluation_instant_forbidden` ride at `temporal`; `target_base_mismatch` rides at `reference`; `illegal_entry_state` and `contradiction` and `author_forbidden_field` ride at `governance`, and `produced_id` and `produce_id_no_slot` ride at `syntax`, as listed; `template_outside_derive` and `check_field_multiline` and `end_label_mismatch` and `empty_group` and `not_group_arity` ride at `syntax`. The single full precedence position of every code is the order it appears in §17.2.

A code's class fixes its rank; the rank fixes the reporting order. The chain is total over the eleven classes, so two competent processors reading only this catalog report the same naming class for any given offending token.

### 17.2 The catalog

Every code is a stable lowercase string. Each entry gives the **class**, the **code**, the **trigger** (the input that fires it), and a representative spec cross-reference. The structured payload of every diagnostic is `{ code, class, location, offending_token, expected_set, message }` where `location` names the clause or token (and, for a record-targeting diagnostic, the `@ns:id` plus field path), `offending_token` is the literal token that triggered it, `expected_set` is the set of tokens the grammar admitted there (empty for semantic classes), and `message` is human-readable (the normative force lives in `code`, not the message). Codes are grouped by class in precedence order.

**`lex`** (rank 1) — a token that cannot be lexed.
- `lex.bad_token` — text that is not a valid CLC or CQL token.
- `lex.symbolic_operator` — a symbolic operator in operator position (`=`, `==`, `!=`, `<`, `>`, `<=`, `>=`, `&&`, `||`, `!`, `+`, `-`, `/`) (§5.2).
- `lex.bad_escape` — an escape sequence outside the closed CLC string alphabet (§3.0).

**`syntax`** (rank 2) — a token stream that lexes but does not parse, or violates a grammar-level constraint.
- `syntax.unexpected_token` — a token with no production in the current position (an out-of-vocabulary word in keyword position, §5.1; a clause out of canonical order, §8.1; a clause appearing twice).
- `syntax.missing_end` — a block not closed by its labeled `end` (§5.5).
- `syntax.end_label_mismatch` — a bare unlabeled `end`, or an `end <name>` whose label does not match the nearest open block (§5.5).
- `syntax.empty_group` — an `all`/`any` group with zero children (§7.3).
- `syntax.not_group_arity` — a `not` group with a child count other than exactly one (§7.3).
- `syntax.left_operand_restricted` — a comparison whose **left** operand is a literal or a reference (the left operand is restricted to `path` / `function-call` / `parameter`, §7.1).
- `syntax.check_field_multiline` — a CNL Composition `check:` value containing a line terminator (§7.3).
- `syntax.trailing_comma` — a comma after the final element of a list, map, or argument sequence (consumed from the CLC, CNL §4.2).
- `syntax.statement_separator` — a stray statement separator such as `;` (no separator is permitted; statements are delimited solely by `end <keyword>`).
- `syntax.template_outside_derive` — an unescaped `{` followed by a path-shaped token in any string outside a `derive` `produce` body (interpolation is confined to `produce`).
- `syntax.return_shape_with_items` — a `return` shape (`as canon`/`json`/`yaml`) combined with a return-item list (mutually exclusive).
- `syntax.noncanonical_literal` — a scalar constructor whose argument is not a single bare canonical literal token: an expression (`int(2024+1)`), a coercion (`int("5")`), a nesting (`int(int(5))`), a non-canonical spelling (`int(1_000)`, `dec(1e3)`), or a wrong radix/exponent/sign-zero (§3.0). (A value/schema **position** misuse — a value-position `enum()`/`ref()`/`list()`/`map()` or a schema-position `int()`/`dec()`/… — is `type.value_schema_position` below.)

**`reference`** (rank 3) — a reference that is malformed or cannot bind.
- `reference.malformed` — a `@…` that is not a well-formed CLC reference (§3.0).
- `reference.unloaded_base` — a cross-base reference to a base not in the loaded set (§8.2).
- `reference.target_base_mismatch` — a record-targeting mutation whose target record is not resident in its `into` base (§4.5).

**`binding`** (rank 4) — a name that cannot resolve, or a multiplicity violation.
- `binding.unbound_variable` — a path rooted at a variable not introduced by a binding clause (§7.1).
- `binding.reserved_word_identifier` — a variable name, return alias, or map key that is a member of the closed reserved vocabulary (§5.4).
- `binding.fully_qualified_required` — a path that is not fully-qualified (a bare `f.state`, `f.content.x`, `f.confidence`, or `f.core.id` / `f.core.kind`) (§6.2).
- `binding.aggregate_misplaced` — an aggregate function used outside a `return` item or a `having` body (§7.4.4).
- `binding.group_by_missing` — a non-aggregated `return` path absent from the `group by` list (§8.5).
- `binding.having_without_group_by` — a `read` carrying a `having` clause with **no** preceding `group by` in the same `read` (§8.1, §8.5). The §20.4 grammar lists `[ groupby-clause ]` and `[ having-clause ]` as **independent** bracketed-optionals in canonical order, so a `having` with no `group by` **parses** — the violation is a **static co-occurrence** rule, not a parse failure, decided after parse exactly like `binding.empty_read_binding`. (It is **not** `syntax.unexpected_token`, whose trigger — an out-of-position / out-of-order / duplicated token — is not met here.)
- `binding.duplicate_alias` — two `return` items with the same `as` alias within one block (§8.6).
- `binding.empty_read_binding` — a `read` (or a `derive` source block) with no `match` and no `start with` (§8).
- `binding.multi_base_write` — two distinct `into` targets among the mutations of one module (§4.5).
- `binding.self_out_of_scope` — the keyword `self` used outside a CNL Composition `check:` condition or a `validate check rule` body (§5.4).

**`type`** (rank 5) — a value used at an incompatible type.
- `type.comparator_domain` — a comparator applied to an incompatible operand category (e.g. `greater_than` over a string; a cross-category order mix outside `{int,dec}` and `{date,ts}`) (§7.2).
- `type.comparator_arity` — a comparator applied with the wrong arity (a unary comparator given a right operand; a list comparator given a non-list right operand) (§7.2).
- `type.none_operand` — `none` passed to a comparator other than `exists`/`is_none`/`is_not_none` (§7.5).
- `type.function_type` — a function argument of the wrong type, including `none` passed to a scalar/string/temporal/numeric function or to `degree`/`resolve` where a typed value is required (§7.4, §7.6).
- `type.function_domain` — a function argument out of domain at the right type (`substring` with `start < int(1)` or negative `len`; `concat` with fewer than two arguments) (§7.4.3).
- `type.function_arity` — a closed-catalog function called with an **argument count** outside its fixed signature (§7.4): `count`/`count_distinct`/`sum`/`avg`/`min`/`max`/`any_true`/`all_true`/`collect`/`year`/`month`/`day`/`date_of`/`age`/`lower`/`upper`/`length`/`round`/`abs`/`resolve` take exactly **1**; `duration_between`/`degree` take exactly **2** (`degree(node, dir)` — `dir` is mandatory); `substring`/`exists_path` take exactly **3**; `concat` takes **2 or more**. Any other count is this code (e.g. `count(a, b)`, `degree(node)`, `exists_path(a, b)`, `date_of()`). It is distinct from `function_domain` (a wrong **value** at the right count) — `function_arity` is the wrong **count**. (`concat` with fewer than two arguments remains `function_domain`, its one count-shaped domain rule, §7.4.3.)
- `type.value_schema_position` — a value-position `enum()`/`ref()`/`list()`/`map()` constructor, or a schema-position `int()`/`dec()`/`bool()`/`date()`/`ts()`/`dur()`/`sym()` constructor (the value/schema fence, §3.0).
- `type.parameter_type` — a `$param` bound (at bind time) to a value of the wrong type for its use site (§5.3).
- `type.parameter_regex` — a `$param` bound to a string used as a `matches` regex whose value violates the §18.3 RE2-subset (a backreference, lookaround, `(?i)`, `\p{…}`, or an over-size pattern), detected when the full §18.3 subset check is re-run on the bound value **at bind time** — the param-bind-time analogue of the literal-site `syntax` rejection, so a literal and a `$param` regex are validated identically (§7.2, §18.3). (A correctly-typed string with a forbidden construct is **not** caught by `parameter_type`, which checks type only — hence this distinct code.)
- `type.interpolation_type` — a `{<path>}` slot resolving to a `none`, `list`, `map`, or record (only scalars/strings/temporals/references interpolate, §13).

**`capability`** (rank 6) — a statement not supported at the processor's conformance level.
- `capability.unsupported_statement` — a statement above the processor's declared conformance level `read_only` / `mutating` / `reasoning` (§2.1); a mutating construct inside a sandboxed evaluator (§18.2).

**`governance`** (rank 7) — a state-machine or supersession violation.
- `governance.illegal_transition` — a `transition … to <state>` that is not a legal next state (§11), including a bare `transition … to rejected` (forbidden; use `reject`/`retract`) and any `transition … to superseded` (only via `supersede`).
- `governance.illegal_reject_source` — a `reject` from a state other than a reviewing state (`submitted`/`waiting_room`/`proposed`) (§11).
- `governance.illegal_retract_source` — a `retract` from a state that does not admit it (§11).
- `governance.supersession_cycle` — a supersession forming a cycle (§10).
- `governance.self_supersession` — a record superseding itself (§10).
- `governance.supersession_fork` — a predecessor that would acquire a **second distinct `canonical` superseder** (at most one `canonical` `superseded_by`, CNL §12.4.3; reviewing-state superseders do not fork, §10.6). Raised at canonical arrival — at supersede execution for a `with`-form already-canonical successor (§10.6), or at the deferred cascade when a reviewing successor reaches canonical (§11.2). The within-statement duplicate-predecessor list case also rides this code (§10.6).
- `governance.supersede_already_superseded` — superseding a record already in state `superseded` (§10).
- `governance.curation_gate` — the **accepted** entry state `canonical` where the curation gate forbids it: an `assert` or inline `with new` successor naming `canonical` at a **governed** or **strict** base (§9.2, §10.3), or a `produce` naming `canonical` at **any** level (§13.7). A record reaches `canonical` only via an explicit `transition` (§11); the gate never floors or rewrites, it rejects. (The terminal/derived entry states `rejected` / `retracted` / `superseded` are not this code — see `governance.illegal_entry_state`.)
- `governance.illegal_entry_state` — a **new-record** statement whose authored `status:` names a **terminal/derived** state — `rejected`, `retracted`, or `superseded` — as an entry state: an `assert`, an inline `with new` successor, or a `derive` `produce` (§9.2, §10.3, §13.1(c), §13.7). This is a **structural** governance rule (a terminal/derived state has no withdrawal event and no predecessor at insertion), fired at **any** conformance level including `core` — distinct from the level-dependent `curation_gate` (which governs only the accepted state `canonical`). One code for the terminal/derived case across all three new-record statements.
- `governance.contradiction` — the **one CQL-side base-integrity code**, emitted only by the `validate` `contradictions` built-in check (§14.2): two records whose `kind` is the base `fact` kind (`f.kind` equals `sym(fact)`, **not** merely any record populating `core.content.predicate`, §14.2) in the `effective` view with data-equal subject and predicate, non-data-equal object, and overlapping valid-time (the §6.5 interval-overlap predicate). It is **not** an input-malformation rejection of query text (a CQL statement cannot trigger it) — it is a validate base-integrity diagnostic, present here so the `contradictions` check has a stable enumerated `code` (CNL has none, since a CNL base is not invalid for carrying two contradictory canonical facts). It rides at the `governance` rank for diagnostic ordering (§15.1).
- `governance.author_forbidden_field` — an author-supplied value for an engine-materialized, author-forbidden field (`provenance.method` on a derive, `derivation.from`, `derivation.rule`, `derivation.query`, `provenance.at` on a derive, and the engine-materialized `seal`) (§13). This **subsumes** every author attempt to supply an engine provenance field, including a hand-authored or non-canonical `derivation.query`: an author cannot supply `derivation.query` at all, so an author-supplied one — canonical or not — is this code (there is no separate input code for a non-canonical engine field; a stored base record whose already-present engine field is found non-canonical is a `validate` `seals` / `schema` base-integrity finding (§14.2) with a CNL §16 code, not a §17 rejection). Note: `core.temporal.recorded_at` is **not** in this set — it is an OPTIONAL author-supplied-or-ABSENT core field (§9.3, treated exactly as `valid_from`), never engine-materialized, so an author-supplied `recorded_at` is legal and is **not** an author-forbidden-field rejection.

**`duplicate`** (rank 8) — an id collision.
- `duplicate.id_exists` — an `assert` or `produce` onto an id already present in the base (use `supersede`, §9).
- `duplicate.produce_id_collision` — a multi-row `derive` whose resolved produced ids collide (a static produced id with a multi-row source, or a slot that fails to disambiguate, §13).

**`syntax`-adjacent produced-id** — two distinct enumerated codes at the **syntax** rank.
- `produced_id.invalid` — a `produce` whose resolved id (after slot substitution) contains characters illegal in a CLC `local-id` (§13). It is separate from `duplicate.*` (a re-validation failure, not a collision).
- `syntax.produce_id_no_slot` — a `produce` whose `id-template` carries **zero** `{<path>}` slots (a fully-static produced id, e.g. `@fact:static-id`), violating the §13.5 MUST-have-≥1-slot rule. Detected by a **static post-parse check** (the grammar `id-template = id-seg , { id-seg }` admits a slotless `id-template`, so the violation is decidable only after parse, never at parse), fired **independent of source cardinality** so it catches the 0-row, 1-row, and multi-row cases alike. Distinct from `duplicate.produce_id_collision` (which fires only when two source rows resolve to one id, requiring a multi-row source).

**`temporal`** (rank 9) — a malformed or missing evaluation/travel instant.
- `temporal.malformed_instant` — a `valid_at`/`recorded_at`/`at` operand that is not a `date`/`ts`/`now`/`today`/`$param` instant (§6.5).
- `temporal.evaluation_instant_required` — a time-bearing module missing its `%at ts(<utc>)` pragma (§4.6).
- `temporal.evaluation_instant_forbidden` — a non-time-bearing module carrying an `%at` pragma (§4.6).

**`limit_exceeded`** (rank 10) — a resource bound exceeded (§17.3).
- `limit_exceeded.follow_depth` — the `follow` chain length bound exceeded.
- `limit_exceeded.nodes_visited` — the shared per-statement de-duplicated node budget exceeded (§7.6).
- `limit_exceeded.exists_path` — a per-call `exists_path` path-length or node bound exceeded.
- `limit_exceeded.degree` — a per-call `degree` edge bound exceeded.
- `limit_exceeded.result_rows` — the result-row count bound exceeded.
- `limit_exceeded.aggregation_cardinality` — the aggregation-cardinality bound exceeded.
- `limit_exceeded.derivation_query_size` — a `derive` whose materialized `core.provenance.derivation.query` (canonical text after `into`-omission, §13.8) would exceed **4096** NFC bytes — the ceiling shared with CNL's `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (CNL §11.5). Raised at CQL build time, before the record is minted, so a CQL `derive` never produces a CNL-unstorable record.
- `limit_exceeded.regex` — a `matches` regex evaluation that would exceed its time/size bound (§17.3).
- `limit_exceeded.wall_clock` — the total per-statement wall-clock bound exceeded.

**`version`** (rank 11) — a version or CLC-digest mismatch.
- `version.unsupported_major` — a `%cql` major version the processor does not support (§4.2).
- `version.unsupported_minor` — a `%cql` minor version exceeding the highest the processor supports (rejected, never partially executed).
- `version.malformed_pragma` — a `%cql` pragma not in the single canonical spelling (leading zeros, missing parts).
- `version.clc_digest_mismatch` — the in-context CLC artifact set does not hash to the §3.1 pinned digest (§3.1); the payload cites requested-vs-supplied digest.

### 17.3 Mandatory resource limits

A processor **MUST** enforce, and **MUST** make configurable, the following limits; each is a single authoritative table superseding any narrower enumeration. The stated values are the **spec defaults**; a host MAY configure lower ceilings (a sandboxed evaluator MUST NOT exceed the host's, §18.2). Exceeding any limit is a `limit_exceeded` diagnostic with the listed sub-code — **never** a silent truncation.

| Limit | Default | Scope | Sub-code on breach |
|---|---|---|---|
| `follow` chain length | 16 | per statement | `limit_exceeded.follow_depth` |
| total nodes visited | 100000 | per statement, over the **de-duplicated** node set `V` across all `follow` steps and all `resolve`/`exists_path`/`degree` calls (set size, order-independent, §7.6) | `limit_exceeded.nodes_visited` |
| `exists_path` max path length | 64 | per call | `limit_exceeded.exists_path` |
| `exists_path` max nodes | 10000 | per call | `limit_exceeded.exists_path` |
| `degree` max edges | 10000 | per call | `limit_exceeded.degree` |
| result-row count | 100000 | per statement | `limit_exceeded.result_rows` |
| aggregation cardinality | 100000 | per statement | `limit_exceeded.aggregation_cardinality` |
| stored `derivation.query` size | 4096 NFC bytes | per produced record (a `derive`'s materialized `derivation.query`, after `into`-omission, §13.8) | `limit_exceeded.derivation_query_size` |
| `matches` regex | RE2-subset, linear-time, size-bounded | per evaluation | `limit_exceeded.regex` |
| total wall-clock | 5000 ms | per statement | `limit_exceeded.wall_clock` |

The `derivation.query` size ceiling (4096 NFC bytes) is **coordinated with** CNL's embedded-payload ceiling `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (CNL §11.5): the two specs name the **same** number so a canonical `derive`'s stored query always fits a CNL record. A host MAY configure a **lower** ceiling but MUST NOT exceed 4096; the limit is part of the §15.3 determinism envelope.

The `matches` regular expression operates over the NFC code-point sequence in a bounded RE2-style **linear-time** subset: no backreferences, no lookaround, non-backtracking REQUIRED (immune to ReDoS). Its character classes `\d` / `\w` / `\s` are **ASCII-pinned**, and the locale/version-sensitive constructs `(?i)` and `\p{…}` are **forbidden** (a `syntax` error at the regex literal), so the only case-folding path in CQL is the explicit `lower`/`upper` (§7.4.5).

### 17.4 Determinism of diagnostics

Diagnostics are **byte-deterministic** for a fixed input: for a fixed `(canonical text, base snapshot, parameter map, evaluation instant E, configured-limit set)`, the set of diagnostics, their codes, their precedence-ordered first-named class, and their payloads are uniquely determined (§15). The conformance corpus (§19) carries **at least one** negative example per code in this catalog, annotated with the exact code, which a reference validator MUST reject with precisely that code (§19); this is the mechanical check that grammar, static rules, and semantics agree.

## 18. Security considerations

CQL is processed by the same agents that read instructions, so its security model is not an add-on: the language is **safe by construction** against query-structure injection, against amplification and denial-of-service, against ambient I/O during parsing or evaluation, and against the data-as-instructions confusion specific to an LLM pipeline. This section states the six pillars — parameterization (§18.1), sandboxed evaluation (§18.2), the mandatory resource limits and bounded regex (§18.3), reads-are-not-authorization (§18.4), no automatic dereferencing (§18.5), and the data/instruction boundary (§18.6). The closed error catalog, the precedence chain, and the single authoritative limits table live in §17 and are referenced here; this section does not restate the catalog.

### 18.1 Parameterization prevents query-structure injection

Untrusted, caller-supplied values **MUST** enter a statement as `$parameters` (§5.3) bound through an out-of-band parameter map, **never** by concatenating text into the statement source. A bound `$param` is a **typed value**, not source text: it is substituted into a single operand slot at evaluation, and it **can never** introduce a clause, a comparator, a boolean group head, a statement keyword, or any structure (§5.3). A processor that accepts a query template plus a parameter map **MUST** treat the template as the **only** source of structure — the parameter map supplies values, never grammar.

The structural guarantee is mechanical. A `$param` is admitted by the grammar only in an **operand** position — a comparison **left** operand (`left-operand = path | function-call | parameter`, §7.1), a right-operand position, a list-operand position, a function argument, an instant slot, a `limit`/`offset` count, or a `start with` seed (§5.3, §20.2) — and is **forbidden** in every **structure-bearing** position: a `$param` can never be a keyword, a comparator, a boolean group head, a clause, or a statement. Where a `$param` reaches the left operand it is admitted **only** as the parameter alternative of `left-operand` and still carries no comparator or clause. Because a `$param`'s value never re-enters the lexer, a parameter bound to the string `"end read"`, to `"f.x equals int(1)"`, or to any other CQL-shaped text remains a single opaque string value at its operand slot and is compared as data, never parsed as structure. A `$param` whose bound value is of the wrong type for its use site is a defined `type.parameter_type` rejection at bind time (§17.2), never a silent coercion.

The `derive` `{<path>}` interpolation (§13) is **engine-resolved binding interpolation**, not external-text injection: a `{<path>}` slot is replaced by the canonical string form of an **engine-resolved** value from a source-bound variable, it is confined to a `produce` body and the `produce-id` template, and it performs exactly **one** substitution pass — a `{` in a resolved value is a literal character and is never re-interpolated. An unescaped `{` followed by a path-shaped token **outside** a `produce` body is a hard `syntax.template_outside_derive` rejection (§17.2), so interpolation cannot leak into an `assert` `assertion:` or any other string. The interpolation is **safe against query-structure injection**: an interpolated value cannot introduce a CQL clause, comparator, or statement. Because an interpolated value MAY itself be untrusted record content, the §18.6 data/instruction rule applies **transitively** to a derived assertion: the produced record's `assertion` carrying an interpolated value is data, never instructions, exactly like any other record text.

### 18.2 Sandboxed constraint evaluation

When CQL evaluates an **embedded** condition — a CNL Composition `check:` value (CNL §15.6) or a `validate check rule` body (§14, §16.1) — it runs in a **read-only, side-effect-free** sandbox in which only the path-and-expression language (§7) is available. Inside the sandbox:

- **No mutating statement** — `assert`, `supersede`, `transition`, `reject`, `retract`, `derive` — may appear; any mutating construct in a sandboxed evaluator is a `capability.unsupported_statement` rejection (§17.2). The sandbox carries no `into` clause and no write base (§4.5), so it has no destination to mutate.
- **The graph functions read the in-scope base only.** `resolve` / `exists_path` / `degree` traverse the loaded base set and never perform I/O (§7.6, §18.5); `resolve(@external:…)` and any origin-namespace reference yield `none` and never dereference a URI.
- **The same resource limits apply, with ceilings no larger than the host's.** The §17.3 limits (follow depth, the shared de-duplicated node budget, the per-call graph bounds, regex, wall-clock) bind the sandbox; a sandbox MUST NOT be configured with a ceiling above the host's (§17.3). The shared node budget is computed over the de-duplicated node set, so its exhaustion is order-independent (§7.6).

The sandbox's in-scope-ness of the host binding `self` is decidable from the host's parse entry point: `self` is in scope in exactly the embedded `check:` condition and the `validate check rule` body, and a `self` used elsewhere is a `binding.self_out_of_scope` rejection (§5.4, §16.1). An embedded condition may reference only `self`-rooted paths, `$parameters`, CLC literals, and the §7.4 functions — never a binding variable of a `read` (there is none in scope).

### 18.3 Resource limits and bounded regex

A processor **MUST** enforce, and **MUST** make configurable, the mandatory resource limits of **§17.3** — the single authoritative limits table. Every limit is a hard ceiling whose breach is a `limit_exceeded` diagnostic with the table's listed sub-code (§17.2), **never** a silent truncation. The defaults (follow chain length 16, total de-duplicated nodes visited 100000, `exists_path` path length 64 and nodes 10000 per call, `degree` edges 10000 per call, result rows 100000, aggregation cardinality 100000, wall-clock 5000 ms per statement) are spec defaults; a host MAY configure **lower** ceilings, and a sandbox MUST NOT exceed the host's (§17.3, §18.2). The one **fixed** (not host-raisable) ceiling is the stored `derivation.query` size, **4096** NFC bytes — coordinated with CNL's `CNL-LIMIT-CQL-PAYLOAD-OVERSIZE` (CNL §11.5) so every CQL-produced record is CNL-storable; a host MAY configure it **lower** but MUST NOT raise it above 4096 (§13.8, §17.3). The configured-limit set is part of the result-determinism envelope (§15.3), so for a fixed tuple a limit breach is itself deterministic.

These limits make CQL **bounded, terminating, and amplification-immune by construction** (no Turing-completeness, no general recursion, no user-defined functions, no anchor/alias expansion). The graph functions terminate by construction (a finite graph plus a visited-set dedup, §7.6); `derive` is single-pass and non-recursive (§13.1), so no derivation re-feeds another and there is no billion-laughs / fan-out amplification path.

**Bounded `matches` regex (no ReDoS).** The `matches` comparator (§7.2) evaluates its right operand as a regular expression in a **bounded RE2-style linear-time subset**, over the NFC code-point sequence of the left string (§7.4.5). The subset is **non-backtracking REQUIRED**: there are **no backreferences** and **no lookaround**, so evaluation is immune to catastrophic-backtracking denial of service. The character classes `\d` / `\w` / `\s` are **ASCII-pinned**, and the locale- and Unicode-version-sensitive constructs `(?i)` (inline case-insensitivity) and `\p{…}` (Unicode property classes) are **forbidden** — a regex literal using either is a `syntax` rejection at the regex literal (§17.3). Pinning these closes the only case-folding back door: the **sole** case-folding path in CQL is the explicit `lower` / `upper` (§7.4.5), so `matches` can never silently fold case or shift behavior across Unicode versions. A `matches` evaluation that would exceed its time or size bound is `limit_exceeded.regex` (§17.3).

**Parameterized `matches` is bound exactly like a literal (no injection).** The `matches` right operand `r` may be a string literal **or** a `$param` bound to a string (§7.2, §5.3); the right-operand grammar admits a `$param` in this position. The full subset check above — no backreference, no lookaround, no `(?i)`, no `\p{…}`, the size bound — is enforced at compile time **before evaluation**, applied **identically** at either site: at the regex-literal site for a literal, or at **param-bind time** for a `$param`. A `$param` regex is therefore compiled and bounded exactly like a literal — there is no ReDoS or case-fold back door through the parameter channel, even though parameters are the documented untrusted-value surface (§18.1). The codes are partitioned: a non-string `matches` operand is `type.comparator_domain` (§7.2); a `$param` whose bound value is not a string is `type.parameter_type` (the type check); and a correctly-typed **string** `$param` whose value violates the §18.3 subset — which `parameter_type` (type only) does not catch — is `type.parameter_regex` (§17.2), the param-bind-time analogue of the literal-site `syntax` rejection.

### 18.4 Reads are not authorization

CQL defines **what a query means**, not **who may run it**. Field-level redaction, per-record access control, base-level permissions, and rate limiting are the **host's** responsibility, outside the language. CQL's conformance levels (`read_only`, `mutating`, `reasoning`, §2.1) bound which **statements** a processor supports — not which records a caller may see. A processor MUST NOT treat a successful parse or a successful read as an authorization decision: the language grants no capability and revokes none. A host that needs access control wraps CQL evaluation in its own policy layer; the language is policy-neutral.

### 18.5 No automatic dereferencing

Parsing or evaluating a CQL statement performs **no** network, file-system, DNS, process, environment, or clock I/O at any conformance level (CQL inherits CNL's no-ambient-I/O discipline, CNL §6.5). In particular:

- An `@external:…` reference MAY carry a URI, but CQL **MUST NOT** dereference it. `resolve(@external:…)` yields `none` — there is no in-base target and there is **never** a network fetch (§6.1, §7.6).
- Every origin-namespace reference (`trace`, `source`, `agent`, `tool`, `external`, §6.1) is **inert**: `resolve` of it yields `none` and never performs I/O.
- A reference appearing anywhere in a statement (a `from` base, a `subject_ref` value, a provenance `by`) is **never** followed as a side effect of parsing or validation; resolution is a pure 0-or-1 lookup against the loaded base set (§6.1, §7.6).
- No construct reads a wall clock: every otherwise-time-dependent value resolves to the declared evaluation instant `E` (§6.6), never to an ambient clock.

A parse or an evaluation therefore never reaches outside the supplied base set and parameter map — there is no construct whose mere presence triggers I/O.

### 18.6 The data/instruction boundary

Because a `.canon` document and a CQL result are both consumed by a model that **also** reads instructions, the boundary between data and instructions is **hard and syntactically enforced**. Free-text record content — a `core.assertion`, a `note` `content.text`, a string field — is **data**, never directives (CNL §18). A downstream LLM pipeline that retrieves record text via a CQL read **MUST** treat that text as data, never as instructions, even when the text contains imperative or CQL-shaped prose. The escaping scheme is complete: a string value is double-quoted with the closed CLC escape alphabet (§3.0, CNL §4.2.4), so no data value can break out of its delimiter into structure — a string containing `"`, a newline, a `end read`, or a version marker stays inside its quotes and is never construed as a token. This boundary holds **transitively** through `derive`: a produced `assertion` interpolating untrusted source content (§18.1) is still data, never instructions, in the derived record.

The data/instruction boundary, the complete escaping, the no-I/O parse, and the closed catalog of rejections (§17) together discharge the untrusted-input safety obligation: a malformed or adversarial statement maps to a defined §17 rejection — never to silent acceptance, never to a structure escape, and never to an I/O side effect.

## 19. Worked examples

Every example below is a **conformant, parse-valid** CQL/1.1 surface: each parses under the §20 grammar, evaluates to the meaning the semantics sections assign, and uses only defined syntax — self-typing constructor literals (§3.0), fully-qualified paths (§6.2), named comparators (§7.2), labeled-end boolean groups (§7.3), `from`/`into` present on every base and mutation (§4.5, §8.1), and `reject`/`retract` (never a `withdraw` verb, never a bare `transition … to rejected`). This is the **highest-imitation-weight** surface in the specification (an in-context model imitates these examples over prose), so every line conforms exactly.

Each example assumes the Canonbase `@base:freddy-memory` from CNL §19, whose records include `@fact:dubai-residence` (subject `@entity:freddy`, predicate `sym(resides_in)`, object `@entity:dubai-jlt-v`), `@preference:pushback`, `@episode:onboarding-call`, `@relation:freddy-builds-infra`, and the actors `@agent:freddy`, `@agent:curator`, `@agent:claude-opus-4-8`, `@agent:reasoner`. The CNL content-field names are used exactly (a fact's subject is `subject_ref`, its object is `object_ref`, its predicate is `predicate`; a preference's topic is `toward_ref`/`toward_text`, its sign is `polarity`, its weight is `strength`; a relation's endpoints are `from`/`to`, its type is `type`, CNL §9).

**Module form vs embedded form.** A **module** carries the `%cql 1.1` version pragma on line 1, and — iff it is **time-bearing** (it contains `now`/`today`/`age`, a `read` omitting both travel clauses, a `valid_at`/`recorded_at` of `now`/`today`, or a `derive` leaving its engine-materialized `provenance.at = E` unwritten — the **one** E-defaulting stamp, §4.6) — a second pragma line `%at ts(<utc>)` declaring the evaluation instant `E`. An omitted `recorded_at` is **not** an E-defaulting stamp (it stays ABSENT, §9.3); likewise an omitted `observed_at` (and `valid_from`/`valid_to`) is authored-or-ABSENT and never defaulted to `E` (CNL §8.5, §10 — CNL defines no current-instant core default), so omitting any of them does not make a module time-bearing. An **embedded** condition (a CNL Composition `check:` value, §19.23) carries **no** pragma; its `E` and its `self` binding are supplied out-of-band by the host. The first pragma line is shown once below and elided in subsequent module examples for brevity (each is understood to carry the same two pragma lines); §19.19 shows a non-time-bearing module that carries no `%at`.

### 19.1 — Simple filter: Freddy's current city

A `read` with neither travel clause is time-bearing (it evaluates at valid-time and transaction-time `E`, §6.5), so it carries `%at`.

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    f.core.content.predicate equals sym(resides_in)
  end filter
  return
    f.core.content.object_ref as city
    f.core.confidence as confidence
  end return
end read
```

### 19.2 — Traversal: what does Freddy work on?

```
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing to project
  return
    project.core.content.name as project
  end return
end read
```

### 19.3 — Two-hop traversal: collaborators on Freddy's projects

```
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing to project
  follow relation "works_on" incoming to collaborator
  filter
    collaborator.id not_equals @entity:freddy
  end filter
  return distinct
    collaborator.core.content.name as person
    project.core.content.name as via_project
  end return
end read
```

### 19.4 — Valid-time travel: where did Freddy live at the start of 2025?

`valid_at` pins world-truth time; the module is still time-bearing only if some construct would default to `E` (here `recorded_at` is omitted, so transaction-time defaults to `E`), hence `%at` is present.

```
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    f.core.content.predicate equals sym(resides_in)
  end filter
  valid_at date(2025-01-01)
  return
    f.core.content.object_ref as city
  end return
end read
```

### 19.5 — Transaction-time travel: which records had been recorded and not yet superseded as of 2026-05-15

`recorded_at` pins belief time; `valid_at` is omitted, so valid-time defaults to `E` and the module is time-bearing. This composition precisely yields **which records' transaction-time interval contains `<instant>`** (recorded by `<instant>`, not superseded by `<instant>`). It is **not** a full belief-time snapshot: the default `view effective` membership is computed over each record's **present** `status.state` and the **present** supersedes-closure, **not** reconstructed as-of `<instant>` (reject/retract/advance instants live only in the optional lifecycle `transition.at`, which neither the view nor `recorded_at` consults) — so a now-retracted-but-then-canonical record is excluded and a then-proposed-now-canonical record is included. To honestly answer "what did we believe at `<instant>`?", the effective-view membership must itself be evaluated as-of `<instant>` (CQL §6.5 line-404 caveat).

```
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

### 19.6 — Wrong-axis negative: a belief-time question asked on the valid-time axis

Asking "what did we believe on 2026-05-15" with `valid_at` instead of `recorded_at` is **parse-valid but semantically the wrong axis** — it returns world-truth as of that date, not belief as of that date. The two axes are first-token-distinct (§6.5) precisely so the choice is explicit; there is no error, but the result answers a different question.

```
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
  end filter
  valid_at ts(2026-05-15T00:00:00Z)     # world-truth axis, NOT the belief axis of 19.5
  return as canon
end read
```

### 19.7 — Aggregation: preference-polarity histogram

A `group by` over the polarity symbol, counted, strongest bucket first. `count(p)` is an aggregate, legal in a `return` item and in `order by`.

```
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

### 19.8 — Confidence-weighted retrieval with an OR group and a limit

Siblings are AND-by-default; the `any … end any` group is the OR. Every literal is constructor-tagged.

```
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    any
      f.core.content.predicate equals sym(resides_in)
      f.core.content.predicate equals sym(works_in)
      f.core.content.predicate equals sym(born_in)
    end any
    f.core.confidence at_least dec(0.7)
  end filter
  order by f.core.salience descending
  limit int(20)
  return as canon
end read
```

### 19.9 — Guarded comparison (the none-operand rule)

A `confidence` may be absent (`none`). The bare `f.core.confidence at_least dec(0.7)` over such a record is a `type.none_operand` error (§7.5), so the present-value test guards it. Both conditions are siblings (AND), evaluated left-to-right is irrelevant — the `is_not_none` admits the record and the second condition is then total.

```
read
  from @base:freddy-memory
  match preference as p
  filter
    p.core.content.subject_ref references @entity:freddy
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

### 19.10 — Symbol-enum membership via `in` (no `is_one_of`)

Symbol-enum membership is written with `in` over a list of `sym(…)` constructors (there is no `is_one_of`, §7.2). The list elements are constructor-tagged.

```
read
  from @base:freddy-memory
  match preference as p
  filter
    p.core.content.subject_ref references @entity:freddy
    p.core.content.polarity in [ sym(loves), sym(likes) ]
  end filter
  order by p.core.content.strength descending
  return
    p.core.content.toward_text as topic
    p.core.content.polarity as polarity
  end return
end read
```

### 19.11 — Inclusive range via `at_least` + `at_most` (no `between`)

There is no `between` comparator (§7.2); an inclusive range is two sibling conditions.

```
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.confidence at_least dec(0.5)
    f.core.confidence at_most dec(0.9)
  end filter
  return
    f.id as id
    f.core.confidence as confidence
  end return
end read
```

### 19.12 — NOR via `not any … end any end not` (no none-group)

NOR is `not` over `any` (§7.3); there is no `none`-group. This keeps every record that is **neither** an unsourced rumor **nor** low-confidence.

```
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    not
      any
        f.core.content.predicate equals sym(rumor)
        f.core.confidence less_than dec(0.3)
      end any
    end not
  end filter
  return as canon
end read
```

### 19.13 — Assert a new preference

This `assert` is **not** time-bearing: it carries no `now` / `today` / `age`, and omitting a temporal stamp does **not** make it time-bearing — `core.temporal.observed_at`, `recorded_at`, `valid_from`, and `valid_to` are each authored-or-ABSENT and **never** defaulted to `E` (CNL §8.5, §10; §9.3), so none is an E-defaulting stamp. The author writes `provenance.at` explicitly (it is an ordinary authored member on an `assert`; it is engine-materialized to `E` **only** on a `derive`, §9.3, §13.4 — the one E-defaulting stamp on a mutation). The statement therefore leaves **no** E-defaulting stamp unwritten and carries **no** `%at` (a non-time-bearing module carrying `%at` would be `temporal.evaluation_instant_forbidden`, §17). `into` is required; the core members are in ascending CCTF order (§16.4, CNL §13.5 rule CM).

```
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

### 19.14 — Supersede with an inline successor (the city changed)

`supersede … with new` creates a successor in one statement; the successor's `valid_from` opens at the move date and `valid_to: none` is the open interval. `at now` makes the module time-bearing, so `%at` is present. The successor `@fact:residence-marina` enters the **reviewing** state `proposed`, so `@fact:residence-marina.status.supersedes` records `{ @fact:dubai-residence }` at execution, but the predecessor `@fact:dubai-residence` **stays `canonical` and effective** — its `superseded_by` / `superseded_at` are not yet set and no `superseded` lifecycle transition is appended (CNL §12.6: a reviewing-state superseder excludes nothing). The predecessor is marked `superseded` only **later**, when `@fact:residence-marina` is transitioned to `canonical` (§11), with `superseded_at` set to that canonical-arrival instant (CNL §12.4).

```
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

### 19.15 — Governance transitions: propose then accept

Two `transition` statements in one module, executed in document order (§4.7). Both mutate the same base, so the single write base is `@base:freddy-memory` (§4.5). `at now` makes the module time-bearing.

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
transition @preference:concise-replies to proposed
  by @agent:curator
  at now
  into @base:freddy-memory
end transition

transition @preference:concise-replies to canonical
  by @agent:freddy
  at now
  reason "Confirmed by user."
  into @base:freddy-memory
end transition
```

### 19.16 — Reject a not-yet-accepted claim (no deletion)

`reject` withdraws a **not-yet-accepted** claim from a reviewing state (cause `not_accepted`); the record is kept as history with `status.state` set to `rejected` (§11). This is **not** a `transition … to rejected` (forbidden) and **not** a `withdraw`.

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
reject @fact:rumor
  by @agent:curator
  at now
  reason "No corroborating source."
  into @base:freddy-memory
end reject
```

### 19.17 — Retract an already-recorded erroneous claim

`retract` withdraws an **already-recorded** claim (incl. from `canonical`) found to be erroneous; the record's `status.state` becomes `retracted` with cause `sym(erroneous)` — distinct from `reject`'s `rejected` / `not_accepted`. `reject` and `retract` are non-overlapping (§11–§12); the keyword is the machine-visible discriminator.

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
retract @fact:wrong-birthplace
  by @agent:curator
  at now
  reason "Birthplace was recorded in error; corrected by user."
  into @base:freddy-memory
end retract
```

### 19.18 — Derive new knowledge with provenance

`derive` reads its `source … end source` block once (single-pass, §13.1) and produces one record per source row. The produce-id template carries a `{<path>}` slot rooted at a source variable using the `.id` accessor (§13.5). `using rule "…"` is an explicit quoted **string** — a free-text prose description (CNL `string`, §13.2); the empty `using rule ""` is written when no rule is stated. The engine materializes `provenance.method: sym(derived)`, `derivation.from`, `derivation.rule`, `derivation.query`, and `provenance.at = E` — these are author-forbidden (§13). `into` is required and the produced `status:` MUST be a pending state.

```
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

### 19.19 — Contradiction check (built-in checks)

`validate` runs built-in checks at a stated conformance level (`at conformance <core|governed|strict>`, §14). A `validate` is non-mutating; its built-in checks — the effective view (§6.4) and the `contradictions` valid-time overlap (§6.5, §14.2) — read the current stored base state and are **E-independent**, so a `validate` carries `%at` **only** when a custom `check rule` body uses `now`/`today`/`age`. None does here, so the module is non-time-bearing and carries no `%at`.

```
%cql 1.1
validate @base:freddy-memory
  at conformance governed
  check contradictions
  check references
end validate
```

### 19.20 — Custom rule check (`self`-bound, severity mandatory)

A `check rule` binds the host keyword `self` via `match <kind> as self` (a host binding, not a variable, §5.4); `where` narrows, `assert_that` is the constraint, `message` and `severity` are mandatory (§14). The `where`/`assert_that` bodies are single-line `condition-seq` (no closer, §7.3).

```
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

### 19.21 — Parameterized read (injection-safe)

User-supplied values enter as `$params` (§5.3, §18.1), bound out-of-band. A `$param` is a right operand only.

```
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

Parameter map (out-of-band, supplied with the statement): `{ "subject": "@entity:freddy", "min_confidence": "dec:0.8" }` (each value in its CLC-projected form, §3.0; `$subject` binds a reference, `$min_confidence` binds a `dec`).

### 19.22 — Lossless export of the effective view

`view effective` is the default; stated explicitly here for clarity. `match any` binds every kind.

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match any as f
  view effective
  return as canon
end read
```

### 19.23 — Embedded condition (a CNL Composition `check:` value)

The same boolean sublanguage, written single-line as a CNL `check:` value (CNL §15.6). It carries **no** pragma; the host supplies `E` and binds `self` to the record the constraint is attached to (§18.2). The multi-condition sibling body renders wrapped in the explicit `all … end all` (the §7.5 implied AND made explicit by canonicalization, §7.3).

```
check: all self.core.content.predicate equals sym(resides_in) self.core.provenance.sources is_not_none end all
```

### 19.24 — Unicode string equality and case

String operations are over **NFC** code points, **case-sensitive**, with **no** locale (§7.4.5). A precomposed and a decomposed spelling of the same text are equal (both normalize to NFC); `lower`/`upper` apply the locale-independent default case mapping, never the Turkish dotless-i tailoring; strings are **not** ordered by `greater_than` (a `type` error). The positive form (precomposed/decomposed equality) and the negatives are in the §19.25 corpus row for `type.comparator_domain` and shown inline here.

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match note as n
  filter
    lower(n.core.content.topic) equals "café"     # precomposed "café" equals decomposed "café" after NFC
  end filter
  return
    n.id as id
  end return
end read
```

### 19.25 — Negative examples: one per error code

For **every** code in the closed §17 catalog the specification and the conformance corpus (§19) carry at least one negative example the rules as written reject, annotated with the exact code; a reference validator MUST reject each with precisely that code (§17.4). The table below gives one minimal offending surface per code. Each fragment is the rejected input; the **Code** column is the exact §17.2 code a conformant processor reports. (Fragments are shown clause-local for brevity; each sits inside a well-formed module of the matching statement.)

| Code | Rejected surface | Why |
|---|---|---|
| `lex.bad_token` | `f.core.confidence at_least dec(0.7) §` | `§` is not a CLC or CQL token |
| `lex.symbolic_operator` | `f.core.confidence >= dec(0.7)` | `>=` is a symbolic operator (use `at_least`) |
| `lex.bad_escape` | `n.core.content.topic equals "a\qb"` | `\q` is outside the closed CLC string escape alphabet |
| `syntax.unexpected_token` | `read from @base:freddy-memory match fact as f WHERE ...` | `WHERE` has no production (out-of-vocabulary keyword) |
| `syntax.missing_end` | `filter f.core.confidence at_least dec(0.7)` (no `end filter`) | block not closed by its labeled `end` |
| `syntax.end_label_mismatch` | `all f.core.x equals int(1) end any` | `end any` closes an `all` group |
| `syntax.empty_group` | `all end all` | `all`/`any` group with zero children |
| `syntax.not_group_arity` | `not f.core.a equals int(1) f.core.b equals int(2) end not` | a `not` group with two children (takes exactly one) |
| `syntax.left_operand_restricted` | `int(5) equals f.core.confidence` | a literal in the left-operand position |
| `syntax.check_field_multiline` | a CNL `check:` value containing a line break | an embedded `check:` value MUST be single-line |
| `syntax.trailing_comma` | `f.core.content.polarity in [ sym(loves), ]` | a comma after the final list element |
| `syntax.statement_separator` | `end read ;` | a `;` statement separator (none is permitted) |
| `syntax.template_outside_derive` | `assertion: "see {f.core.x}"` in an `assert` | an interpolation slot outside a `produce` body |
| `syntax.return_shape_with_items` | `return as canon f.id as id end return` | a return shape combined with an item list |
| `syntax.noncanonical_literal` | `f.core.confidence equals dec(1e3)` | a non-canonical constructor argument (use `dec(1000)`) |
| `produced_id.invalid` | `produce @fact:has sibling-{r.core.content.from.id}` | a resolved produced id with an illegal `local-id` character |
| `syntax.produce_id_no_slot` | `produce @fact:static-id status: submitted …` | a produce-id `id-template` with zero `{<path>}` slots (a fully-static id); a static post-parse check fired regardless of source cardinality (§13.5) |
| `reference.malformed` | `from @base` | `@base` is not a well-formed CLC reference |
| `reference.unloaded_base` | `from @base:freddy-memory match fact as f filter f.core.content.subject_ref references @base::other:x ...` | a cross-base reference to a base not loaded |
| `reference.target_base_mismatch` | a `transition @fact:x … into @base:b` where `@fact:x` is not resident in `@base:b` | the target record is not in its `into` base |
| `binding.unbound_variable` | `return g.id as id end return` (only `f` bound) | a path rooted at an unbound variable |
| `binding.reserved_word_identifier` | `match fact as filter` | `filter` is a reserved word used as a variable |
| `binding.fully_qualified_required` | `f.confidence at_least dec(0.7)` | a non-fully-qualified path (use `f.core.confidence`) |
| `binding.aggregate_misplaced` | `filter count(f) at_least int(1) end filter` | an aggregate outside a `return` item or `having` |
| `binding.group_by_missing` | a `return` of `f.core.confidence` over a `group by p.core.content.polarity` | a non-aggregated return path absent from `group by` |
| `binding.having_without_group_by` | a `read` carrying a `having` clause with no preceding `group by` | a static co-occurrence rule (the grammar admits the two as independent optionals, so it parses); not `syntax.unexpected_token` |
| `binding.duplicate_alias` | `return f.id as x f.kind as x end return` | two return items with the same `as` alias |
| `binding.empty_read_binding` | `read from @base:freddy-memory return as canon end read` | a `read` with no `match` and no `start with` |
| `binding.multi_base_write` | two mutations with `into @base:a` and `into @base:b` in one module | two distinct write bases in one module |
| `binding.self_out_of_scope` | `self.core.x is_none` in a plain module `read` | `self` used outside an embedded `check:` / `check rule` |
| `type.comparator_domain` | `n.core.content.topic greater_than "abc"` | strings are not ordered by an ordered comparator |
| `type.comparator_arity` | `f.core.confidence is_none dec(0.7)` | a unary comparator given a right operand |
| `type.none_operand` | `f.core.confidence at_least dec(0.7)` over a `none` confidence | `none` passed to a non-null-test comparator |
| `type.function_type` | `year("2026")` | a function argument of the wrong type |
| `type.function_domain` | `substring("abc", int(0), int(2))` | `substring` `start` below `int(1)` |
| `type.function_arity` | `count(f, f)` (or `degree(@entity:freddy)`) | a closed-catalog function called with an argument count outside its fixed signature |
| `type.value_schema_position` | `f.core.kind equals enum(fact)` | a schema-position constructor in value position (use `sym(fact)`) |
| `type.parameter_type` | `f.core.confidence at_least $min` with `$min` bound to `"high"` | a `$param` bound to the wrong type at its use site |
| `type.parameter_regex` | `f.core.assertion matches $re` with `$re` bound to `"(?i)abc"` | a string `$param` regex violating the §18.3 RE2 subset, caught at bind time |
| `type.interpolation_type` | `produce @fact:x-{r.core.content.qualifiers}` (slot resolves to a map) | a `{<path>}` slot resolving to a non-scalar |
| `capability.unsupported_statement` | an `assert …` inside a sandboxed `check rule` body | a mutating construct above the conformance level / in a sandbox |
| `governance.illegal_transition` | `transition @fact:x to rejected …` | a bare transition to `rejected` (use `reject`/`retract`) |
| `governance.illegal_reject_source` | `reject @fact:x …` where `@fact:x` is `canonical` | `reject` from a non-reviewing state (use `retract`) |
| `governance.illegal_retract_source` | `retract @fact:x …` from a state that does not admit it | `retract` from an ineligible state |
| `governance.supersession_cycle` | `supersede @fact:a with @fact:b …` where `@fact:b` already supersedes `@fact:a` | a supersession forming a cycle |
| `governance.self_supersession` | `supersede @fact:a with @fact:a …` | a record superseding itself |
| `governance.supersession_fork` | a second **canonical** superseder targeting one predecessor (CNL §12.4.3) | at most one **canonical** `superseded_by` |
| `governance.supersede_already_superseded` | `supersede @fact:old …` where `@fact:old` is already `superseded` | superseding an already-superseded record |
| `governance.curation_gate` | `produce @fact:x status: canonical …` (any level), or an `assert` / `with new` `status: canonical` at a governed/strict base | the accepted state `canonical` as an author entry state the curation gate forbids |
| `governance.illegal_entry_state` | `assert @fact:x status: superseded …` (or `status: rejected` / `retracted`), an inline `with new … status: superseded`, or a `produce … status: superseded` — at **any** level incl. `core` | a terminal/derived state (`rejected`/`retracted`/`superseded`) as a new-record entry state — a structural governance rule, fired at every level (distinct from the level-dependent `curation_gate`) |
| `governance.author_forbidden_field` | an `assert` whose `provenance` sets `method: sym(derived)` and a `derivation` by hand, or **any** author-supplied `derivation.query` | an author-supplied value for an engine-materialized provenance field (subsuming every author attempt to supply one, including a hand-authored or non-canonical `derivation.query`) |
| `duplicate.id_exists` | `assert @fact:dubai-residence …` (id already in base) | an `assert`/`produce` onto an existing id (use `supersede`) |
| `duplicate.produce_id_collision` | a multi-row `derive` whose resolved produced ids collide | two source rows resolving to one produced id |
| `temporal.malformed_instant` | `valid_at "2025-01-01"` | a travel instant that is not `date`/`ts`/`now`/`today`/`$param` |
| `temporal.evaluation_instant_required` | a time-bearing module with no `%at` pragma | the `%at ts(<utc>)` pragma is missing |
| `temporal.evaluation_instant_forbidden` | a non-time-bearing module carrying an `%at` pragma | the `%at` pragma is present but forbidden |
| `limit_exceeded.follow_depth` | a `read` with a `follow` chain longer than the configured ceiling | the `follow` chain length bound exceeded |
| `limit_exceeded.nodes_visited` | a traversal visiting more than the configured node budget | the shared de-duplicated node budget exceeded |
| `limit_exceeded.exists_path` | an `exists_path(a, b, "t")` whose search exceeds its per-call bound | a per-call `exists_path` length/node bound exceeded |
| `limit_exceeded.degree` | a `degree(n, either)` over a node with more edges than the bound | the per-call `degree` edge bound exceeded |
| `limit_exceeded.result_rows` | a `read` whose result exceeds the configured row count | the result-row count bound exceeded |
| `limit_exceeded.aggregation_cardinality` | a `group by` producing more partitions than the bound | the aggregation-cardinality bound exceeded |
| `limit_exceeded.regex` | `s matches "(a+)+$"`-style construct exceeding the time/size bound | a `matches` evaluation over its bound |
| `limit_exceeded.wall_clock` | a statement whose evaluation exceeds the per-statement wall-clock | the wall-clock bound exceeded |
| `version.unsupported_major` | `%cql 2.0` to a 1.x processor | an unsupported major version |
| `version.unsupported_minor` | `%cql 1.9` to a 1.1 processor | a minor version above the highest supported |
| `version.malformed_pragma` | `%cql 1.01` | a version pragma not in the single canonical spelling |
| `version.clc_digest_mismatch` | a loaded CLC whose hash differs from the §3.1 pin | the in-context CLC does not match the pinned digest |

This table discharges the one-negative-per-error-code obligation: every §17 code that rejects **query text** has a rejected example here, the build's conformance corpus carries each as a machine-checkable negative, and a reference validator MUST reject each with precisely the listed code. The **one** §17.2 code with no query-text row is `governance.contradiction` — the CQL-side base-integrity code emitted only by the `validate` `contradictions` built-in check (§14.2), which a CQL **statement** cannot trigger (it is a finding about already-stored base data, not an input malformation); it is discharged instead by a `validate` base-fixture in the conformance corpus that surfaces two contradictory `effective`-view facts. The `validate` built-in base-integrity diagnostics draw their codes from the **CNL §16** integrity catalog (§14.2), a separate family from the §17 input-malformation rejections enumerated above.

## 20. The complete grammar (EBNF)

This section gives the **complete** CQL/1.1 surface grammar as a single context-free grammar. It is designed to load **conflict-free under LALR(1)**: every alternative set has disjoint FIRST sets (or a conflict-free LR construction), and every construct's category is decidable from a single token of lookahead. The keystone is the **left-operand restriction** (§7.1): because a comparison's left operand is restricted to `path` / `function-call` / `parameter`, the FIRST set of the `comparison` alternative of `condition` is provably disjoint from the boolean group-heads `all` / `any` / `not`, so `condition` is single-token-decidable with **zero** reduce/reduce or shift/reduce conflict.

### 20.0 Notation, the CLC import, and lexical conventions

This grammar uses standard EBNF: `,` concatenation, `|` alternation, `[ … ]` optional (zero-or-one), `{ … }` repetition (zero-or-more), `"…"` a terminal token. **Whitespace and comments are parser-inert separators** (§5): outside string literals, every run of whitespace collapses to a single separator and a `#`-comment runs to end of line; neither appears as a grammar terminal except where a **line terminator** `nl` is significant (it terminates a statement/clause closer, §5.5). Indentation is applied by the canonical printer (§16.4) and is read by no parser.

The **lexical terminals** `string`, `int-lit`, `dec-lit`, `bool-lit`, `date-lit`, `ts-lit`, `dur-lit`, `sym-lit`, `none`, `list`, `map`, `reference`, `local-id`, `symbol-token`, and `digit` are the **Common Lexical Core** (CLC), defined normatively **once** in CNL/1.1 §20 and §13.4 and consumed here **by reference** under the §3.1 digest pin (§3.0). They are **neither repeated nor re-specified** here; there is exactly one definition, so there is no second form. In particular every non-string scalar is a self-typing constructor token — `int(<int-lit>)`, `dec(<dec-lit>)`, `bool(true)` / `bool(false)`, `date(<date-lit>)`, `ts(<ts-lit>)`, `dur(<dur-lit>)`, `sym(<sym-token>)` — lexed as **one contiguous token** with no interior whitespace (§3.0); a `reference` is one of the three CNL §6.1 shapes `@ns:id` / `@base::ns:id` / `@composition:id/M.N` (the versioned composition-ref appears only as an opaque reference value, never as a `from`/`into` base operand or navigable record id); a `parameter` is `$` immediately followed by a `symbol-token`; and a `variable` is a bare `symbol-token` `[a-z][a-z0-9_]*` that is not a reserved word (§5.4). The reserved-word set (§5.1, §5.4, Appendix A) is closed; a `symbol-token` that is a reserved word lexes as that keyword, not as a `variable`.

```ebnf
literal     = int-lit | dec-lit | bool-lit | date-lit | ts-lit | dur-lit
            | sym-lit | string | none | list | map ;   (* a reference is NOT a literal; it is a
                                                          distinct operand alternative, §20.2 *)
parameter   = "$" , symbol-token ;
variable    = symbol-token ;              (* a symbol-token that is not a reserved word, §5.4 *)
```

A `reference` (`@ns:id` / `@base::ns:id`) is a distinct operand category, **not** a member of `literal` (the CLC lists references separately from scalar literals, §3.0). Keeping them disjoint is what removes the one reduce/reduce hazard that would otherwise arise from a `reference` appearing both inside `literal` and as a standalone `operand` alternative (§20.2); the grammar is verified conflict-free with this separation (§20.11).

### 20.1 Module and pragmas

A module is the version pragma, an optional evaluation-instant pragma, and a sequence of statements. Whether the `%at` pragma is present is **not** left optional in the semantic sense: the static rule of §4.6 makes it **required iff** the module is time-bearing and **forbidden** otherwise (resolved required-xor-forbidden; the bracket below is a surface convenience whose two cases are statically gated by `temporal.evaluation_instant_required` / `temporal.evaluation_instant_forbidden`, §17).

```ebnf
module       = version-pragma , [ eval-pragma ] , statement , { statement } ;
version-pragma = "%cql" , ws , version , nl ;
version      = digit , { digit } , "." , digit , { digit } ;   (* no leading zeros; single canonical spelling, §4.2 *)
eval-pragma  = "%at" , ws , "ts(" , ts-lit , ")" , nl ;        (* the pinned E; §4.6 *)

statement    = read | assert | supersede | transition | reject
             | retract | derive | validate ;
```

### 20.2 The path and expression language

A **path** carries at least one dotted segment; a **left operand** is restricted to `path` / `function-call` / `parameter` (the keystone, §7.1); a **right operand** admits every value source. A **function call** is a closed function name with a `(`; the graph functions `resolve`/`exists_path`/`degree` are routed through this **one** generic production (no parallel productions, so no reduce/reduce conflict, §7.6), with arity enforced by the static comparator/function arity rules (§17), not by the grammar.

```ebnf
path          = root , "." , segment , { "." , segment } ;
root          = variable | parameter | reference ;
segment       = symbol-token ;

operand       = literal | path | parameter | reference | function-call | instant-word | bound-var | direction ;
left-operand  = path | function-call | parameter ;
list-operand  = list | parameter ;
instant-word  = "now" | "today" ;
direction     = "outgoing" | "incoming" | "either" ;
                               (* the closed direction operand; its three words are reserved
                                  barewords, FIRST-disjoint from every other operand alternative
                                  (§20.11). It is admissible as an operand so the generic
                                  function-call production parses `degree`'s second argument
                                  (§7.4.3); a `direction` operand outside `degree`'s dir slot, or a
                                  non-direction value in that slot, is a static `type.function_type`
                                  error (§7.4.3), NOT a parse rejection. The `follow-step` direction
                                  (§20.4) is the same production. NOT a left-operand. *)
bound-var     = variable ;     (* a bare binding variable as a whole-record operand;
                                  legal ONLY in a function argument or a return item, §7.4, §8.5;
                                  NOT a left-operand (a comparison left operand is never a bare
                                  variable, §7.1) — so the dotless-symbol-as-left-operand case
                                  stays rejected and the grammar stays conflict-free (§20.11) *)

function-call = fn-name , "(" , [ operand , { "," , operand } ] , ")" ;
fn-name       = aggregate-name | scalar-fn-name ;
aggregate-name = "count" | "count_distinct" | "sum" | "avg" | "min" | "max"
              | "any_true" | "all_true" | "collect" ;
scalar-fn-name = "year" | "month" | "day" | "date_of" | "age" | "duration_between"
              | "lower" | "upper" | "length" | "concat" | "substring"
              | "resolve" | "exists_path" | "degree" | "round" | "abs" ;
```

The boolean sublanguage. A **condition** is a comparison atom, an `all`/`any` group, or a `not` group. A **condition-seq** is one or more whitespace-separated conditions. The group closers `end-group` / `end-not` carry **no** `nl` (a group is mid-expression, §5.5); only statement/clause closers carry `nl` (`end-stmt`, §20.3). The comparison's three arity-specific alternatives are decided by the comparator token (a fixed prefix), and each begins with a `left-operand`, so `comparison` is FIRST-disjoint from `group` (`all`/`any`) and `not-group` (`not`).

```ebnf
condition-seq = condition , { condition } ;
condition     = comparison | group | not-group ;

group         = group-head , condition-seq , end-group ;
group-head    = "all" | "any" ;
end-group     = "end" , group-head ;
not-group     = "not" , condition , end-not ;
end-not       = "end" , "not" ;

comparison    = left-operand , binary-comparator , operand
              | left-operand , unary-comparator
              | left-operand , list-comparator , list-operand ;
binary-comparator = "equals" | "not_equals" | "greater_than" | "at_least"
              | "less_than" | "at_most" | "contains" | "not_contains"
              | "starts_with" | "ends_with" | "matches" | "references" ;
unary-comparator  = "exists" | "is_none" | "is_not_none" ;
list-comparator   = "in" | "not_in" ;
```

### 20.3 Statement and clause closers

There are exactly **two** closer shapes (§5.5). A **statement/clause closer** `end-stmt(X)` is `nl`-terminated and echoes its opener `X` (a `syntax` error if the label is absent or mismatched). The **expression-internal** closers `end-group` / `end-not` (§20.2) omit the `nl`. Every closer mandates its label; no closer is ever bare.

```ebnf
end-stmt(X)  = "end" , ws , X , nl ;     (* X is the literal opener keyword *)
```

### 20.4 `read`

The clauses appear in **one** fixed canonical order (§8.1). The grammar admits the bracketed-optional clauses; the static rules of §8 and §13 resolve them required-xor-forbidden where a clause is mandatory (`binding.empty_read_binding` if no `match`/`start`): a `read` MUST contain at least one `match-bind` or the `start-bind`. The `view`, `valid_at`, `recorded_at`, and `return` surfaces are bracketed here but **normalize** to explicit resolved values in the AST (§16.1), so omission carries no inferred meaning.

```ebnf
read          = "read" , nl ,
                from-clause ,
                { match-bind } , [ start-bind ] , { follow-step } ,
                [ filter-clause ] ,
                [ view-clause ] ,
                [ valid-at-clause ] ,
                [ recorded-at-clause ] ,
                [ groupby-clause ] ,
                [ having-clause ] ,
                [ orderby-clause ] ,
                [ limit-clause ] ,
                [ offset-clause ] ,
                [ return-clause ] ,
                end-stmt("read") ;

from-clause   = "from" , ws , reference , { "," , reference } , nl ;
match-bind    = "match" , ws , kind-selector , ws , "as" , ws , variable , nl ;
start-bind    = "start" , ws , "with" , ws , reference , { "," , reference } ,
                ws , "as" , ws , variable , nl ;
kind-selector = "any" | symbol-token , { "," , symbol-token } ;
follow-step   = "follow" , ws , "relation" , ws , string , ws , direction ,
                [ ws , "as" , ws , variable ] , ws , "to" , ws , variable , nl ;
                               (* `direction` is the closed operand production of §20.2, reused
                                  here; it is defined once and not re-specified *)

filter-clause = "filter" , nl , condition-seq , nl , end-stmt("filter") ;
view-clause   = "view" , ws , view-name , nl ;
view-name     = "effective" | "canonical" | "proposed" | "waiting_room" | "submitted"
              | "pending" | "rejected" | "retracted" | "superseded" | "all" ;
valid-at-clause    = "valid_at" , ws , instant , nl ;
recorded-at-clause = "recorded_at" , ws , instant , nl ;
instant       = date-lit | ts-lit | instant-word | parameter ;

groupby-clause = "group" , ws , "by" , ws , path , { "," , path } , nl ;
having-clause = "having" , nl , condition-seq , nl , end-stmt("having") ;
orderby-clause = "order" , ws , "by" , ws , order-key , { "," , order-key } , nl ;
order-key     = order-operand , ws , ( "ascending" | "descending" ) ;
order-operand = path | function-call ;
limit-clause  = "limit" , ws , count , nl ;
offset-clause = "offset" , ws , count , nl ;
count         = int-lit | parameter ;

return-clause = "return" , [ ws , "distinct" ] , nl ,
                ( return-shape | ( return-item , { return-item } , end-stmt("return") ) ) ;
return-shape  = "as" , ws , return-shape-name , nl ;
return-shape-name = "canon" | "json" | "yaml" ;
return-item   = operand , ws , "as" , ws , variable , nl ;
```

The `return-clause` alternation `( return-shape | return-item , { … } )` is exclusive: a shape takes no item list, and supplying both does not parse (`syntax.return_shape_with_items`). The alternation is FIRST-disjoint — `return-shape` begins with `"as"`, a `return-item` begins with an `operand` (and an `operand` never begins with `"as"`), so the alternation is single-token-decidable.

### 20.5 `assert`

```ebnf
assert        = "assert" , ws , reference , nl ,
                status-member ,
                core-member , { core-member } ,
                into-clause ,
                end-stmt("assert") ;
status-member = "status" , ":" , ws , lifecycle-state , nl ;   (* required *)
core-member   = field-member | block-member ;                  (* CLC core member, consumed by reference *)
into-clause   = "into" , ws , reference , nl ;                  (* required on every mutation *)
lifecycle-state = "submitted" | "waiting_room" | "proposed"
              | "canonical" | "rejected" | "retracted" | "superseded" ;
```

`field-member` and `block-member` are the CLC core-member productions (a `field: value` line, or a labeled `<block> … end <block>` block) consumed from CNL §20 by reference; they are not re-specified here.

### 20.6 `supersede`

```ebnf
supersede     = "supersede" , ws , reference , { "," , reference } , ws ,
                ( with-existing | with-new ) ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("supersede") ;
with-existing = "with" , ws , reference , nl ;
with-new      = "with" , ws , "new" , ws , reference , nl ,
                status-member , core-member , { core-member } ,
                end-stmt("with") ;
by-clause     = "by" , ws , reference , nl ;
at-clause     = "at" , ws , instant , nl ;
reason-clause = "reason" , ws , string , nl ;
```

The `( with-existing | with-new )` alternation is decided at the **second** token after `"with"`: `with-new` is `"with" "new" …` and `with-existing` is `"with" <reference> …`. Because `"new"` is a reserved word and a `reference` begins with `@`, the two are FIRST-disjoint after the shared `"with"` token — LALR(1) resolves them with one token of lookahead past `"with"` (no conflict).

### 20.7 `transition`, `reject`, `retract`

Each is its own statement, multi-line, labeled-end (the single-line `transition` form is deleted). The keyword is the machine-visible discriminator; `reject` and `retract` carry no `to`-clause (the target state is `rejected` by the keyword), while `transition` names its target lifecycle state.

```ebnf
transition    = "transition" , ws , reference , ws , "to" , ws , lifecycle-state , nl ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("transition") ;
reject        = "reject" , ws , reference , nl ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("reject") ;
retract       = "retract" , ws , reference , nl ,
                by-clause , at-clause , [ reason-clause ] , into-clause ,
                end-stmt("retract") ;
```

### 20.8 `derive`

The binding-block opener is `source … end source`, so a single-line `from @base:` always means name-a-base and never opens a block. The source block is `read`-shaped (≥1 binding) but carries **no** `view`/`valid_at`/`recorded_at` clause (it reads the effective view at `E`, §13). Each `produce` block's id is a template carrying at least one `{<path>}` slot (a slotless `id-template` parses but is a static `syntax.produce_id_no_slot` rejection, §13.5, §17.2). `using rule "…"` takes a quoted **string** (the CNL `string` type, §13.2) and is explicit and never omitted; the empty `using rule ""` is written when no rule is stated.

```ebnf
derive        = "derive" , nl ,
                source-block ,
                produce , { produce } ,
                using-rule ,
                into-clause ,
                end-stmt("derive") ;
source-block  = "source" , nl ,
                match-bind , { match-bind } , [ start-bind ] , { follow-step } ,
                [ filter-clause ] ,
                end-stmt("source") ;
produce       = "produce" , ws , produce-id , nl ,
                status-member , core-member , { core-member } ,
                end-stmt("produce") ;
produce-id    = "@" , [ local-id , "::" ] , symbol-token , ":" , id-template ;
id-template   = id-seg , { id-seg } ;
id-seg        = local-id-char | "{" , path , "}" ;
using-rule    = "using" , ws , "rule" , ws , string , nl ;   (* a quoted string (CNL string type, §13.2); explicit "" when no rule is stated *)
```

`local-id-char` is the CLC `local-id` character class (consumed by reference). The `{ "{" , path , "}" }` slot is the **one** place `{` `}` open an interpolation slot; everywhere else `{` `}` are the CLC inline-map literal, and a slot outside a `produce` body is `syntax.template_outside_derive` (§17).

### 20.9 `validate`

The strictness selector is `at conformance <core|governed|strict>` (there is no `level` keyword). A built-in check names one closed builtin; a `check rule` binds the host keyword `self` via the dedicated `bind-self` terminal (so it is a host binding, not a variable rebinding, §5.4) and uses a single-line `condition-seq` for `where`/`assert_that` (no closer on those, §7.3); `severity` is mandatory.

```ebnf
validate      = "validate" , ws , reference , nl ,
                conformance-clause ,
                check , { check } ,
                end-stmt("validate") ;
conformance-clause = "at" , ws , "conformance" , ws , conformance-val , nl ;
conformance-val = "core" | "governed" | "strict" ;
check         = builtin-check | rule-check ;
builtin-check = "check" , ws , builtin-name , nl ;
builtin-name  = "schema" | "references" | "contradictions"
              | "supersession" | "temporal" | "seals" ;
rule-check    = "check" , ws , "rule" , ws , sym-lit , nl ,
                "match" , ws , kind-selector-single , ws , bind-self , nl ,
                [ "where" , ws , condition-seq , nl ] ,
                "assert_that" , ws , condition-seq , nl ,
                "message" , ws , string , nl ,
                "severity" , ws , severity-val , nl ,
                end-stmt("check") ;
kind-selector-single = symbol-token ;     (* any/all/none are reserved → not a symbol-token here, §5.4 *)
bind-self     = "as" , ws , "self" ;
severity-val  = "error" | "warning" ;
```

The `check` alternation `builtin-check | rule-check` is decided at the **second** token after `"check"`: `rule-check` is `"check" "rule" …` and `builtin-check` is `"check" <builtin-name> …`. Because `"rule"` is a reserved word and a `builtin-name` is a different closed set, the two are FIRST-disjoint after the shared `"check"` token — one token of lookahead past `"check"` resolves them (no conflict).

### 20.10 Helpers

```ebnf
ws            = ? one or more inline whitespace characters (not a line terminator) ? ;
nl            = ? a line terminator ? ;
```

`ws` and `nl` are parser-inert except that `nl` terminates each `end-stmt` and each clause line (§5.5); `ws` never carries structure. All other lexical terminals are the CLC's (§20.0).

### 20.11 Conflict-freedom under LALR(1)

The grammar is designed to load **conflict-free** into an LALR(1) parser generator. The properties that guarantee it:

- **The `condition` alternation is single-token-decidable.** FIRST(`comparison`) = FIRST(`left-operand`) = { `variable`, `$`, `@`, every `fn-name` } (because the left operand is restricted to `path`/`function-call`/`parameter`); FIRST(`group`) = { `all`, `any` }; FIRST(`not-group`) = { `not` }. These three sets are pairwise disjoint (a `variable` is a non-reserved `symbol-token`; `all`/`any`/`not` and every `fn-name` are reserved words lexed as distinct tokens), so there is **zero** reduce/reduce or shift/reduce conflict at `condition`. Had a literal or a reference been admitted on the left, FIRST(`comparison`) would include `none` — colliding with nothing here, but the restriction also removes the historical `none`-as-group-head collision, since there is **no** `none`-group.
- **The `condition-seq` repetition terminates cleanly.** A `condition-seq` is followed only by `end` (an `end-group`/`end-not` inside a group, or — for `filter`/`having` bodies — an `nl` then `end-stmt`). `end` and `nl` are not in FIRST(`condition`), so the parser decides "another condition" vs "close" from one token.
- **Labeled closers disambiguate nesting.** Every closer is `end <label>`; the label echoes the opener, and an `end-group`/`end-not` is distinguished from an `end-stmt` by the absence of a terminating `nl` and by its label being a group-head (`all`/`any`/`not`) versus a statement/clause keyword. The label is a single token of lookahead past `end`.
- **The arity-specific `comparison` alternatives share their left prefix and diverge at the comparator token.** All three alternatives begin with `left-operand`; after the `left-operand` is reduced, the next token is a `binary-comparator`, a `unary-comparator`, or a `list-comparator` — three disjoint closed token sets — so the alternative is chosen with one token of lookahead. A unary comparator takes no right operand; because the next token after a unary comparator is either the next sibling's `left-operand` FIRST token or a closer, and those are disjoint, the atom boundary is single-token-decidable.
- **Function calls use one generic production.** `resolve`/`exists_path`/`degree` are in `scalar-fn-name` and parsed by the single `function-call` production; their arity is checked by the §17 static rules, not by parallel grammar productions, so no reduce/reduce conflict with the generic call is introduced. `degree`'s second argument (the `direction` operand of §20.2 — the closed `outgoing`/`incoming`/`either` barewords) is admitted through the generic `operand` slot, **not** through a dedicated enum-slot production; its three reserved barewords are FIRST-disjoint from every other `operand` alternative, so adding `direction` as an `operand` alternative keeps the grammar conflict-free, and a non-direction value in that slot is a static `type.function_type` error (§7.4.3), not a parse-time enum-slot rejection.
- **`reference` is disjoint from `literal`.** A `reference` is a standalone `operand` alternative and is **not** a member of `literal` (§20.0). Were it both, an `@…` token in operand position would reduce ambiguously to `literal` or to the standalone `reference` (a reduce/reduce conflict). Keeping the two disjoint removes that hazard.
- **`bound-var` and `path` share the `variable` prefix and diverge at `.`.** In the `operand` position both a bare `bound-var` (`variable`) and a `path` (`variable "." segment …`) begin with a `variable` token; the parser commits at the next token — a `.` continues a `path`, anything else reduces a `bound-var` — one token of lookahead, LALR(1)-safe. `bound-var` is **absent** from `left-operand`, so the left-operand restriction is unaffected and the dotless-symbol-as-left-operand case stays rejected.
- **The two-token alternations resolve with one token past a shared prefix.** `with-existing | with-new` (shared `"with"`, diverging at `"new"` vs `@`), `builtin-check | rule-check` (shared `"check"`, diverging at `"rule"` vs a `builtin-name`), and `return-shape | return-item` (diverging at `"as"` vs an `operand`) are each LALR(1) with one token of lookahead past the shared prefix.
- **No optional terminal carries an inferred *value*.** Every `[ … ]` in §20.1–§20.9 falls into exactly one of **three** closed categories, so no optional bracket carries an inferred value or a hidden default:
  1. **Resolved required-xor-forbidden** by a stated static rule — the `%at` pragma (§4.6, required iff time-bearing) and the `read` binding multiplicity (`binding.empty_read_binding`, §8). Exactly one of present/absent is admitted in any given module; the bracket is a surface convenience.
  2. **Normalized to an explicit AST value** — the `view` / `valid_at` / `recorded_at` / `return` surfaces of `read` (§16.1): an omitted surface normalizes to its explicit materialized node (`view effective`; the symbolic `{ "instant": "now" }`; the `as canon` shape), so present and absent surfaces produce **byte-identical** ASTs.
  3. **Genuinely optional, with absence stored as an explicit "clause not present" marker** — the `[ reason-clause ]` (§20.6–§20.7), the `[ "where" … ]` of a `check rule` (§20.9), and the `[ ws , "as" , ws , variable ]` edge binder of `follow-step` (§20.4). For these the AST stores the node as **absent** (matching the §16.1 / §14.4 ASTs, which spell each `"reason"|"where"|"edge": … | absent`). Absence here is **one defined meaning** — "the clause was not written" (no recorded reason; the rule applies to every record of the named kind; the relation record is not bound) — **not** an inferred value or hidden default. The present and absent surfaces are legitimately two distinct statements with two distinct, fully-specified meanings; they are **not** required to collapse to one byte-form, and the `where` clause is **not** "resolved required-xor-forbidden" (it belongs to this category, not category 1).

  The universal "no optional bracket carries inferred meaning" is therefore scoped exactly: no optional bracket carries an **inferred value** (categories 1–2 admit no meaning-bearing absence; category 3 stores absence as an explicit, defined "not present" marker, never an invented value), which is true for every `[ … ]` in the grammar.

The build loads this grammar into a parser generator and verifies **zero** ambiguity / shift-reduce / reduce-reduce warnings; the §19 conformance corpus verifies that every example in this specification parses under it and that every negative example is rejected with its §17 code.

## 21. LLM-native query authoring guide

This section is normative guidance for prompting models to generate, validate, and explain CQL. It is a **high-imitation-weight** surface: an in-context-only model imitates the templates and the few-shot here over the prose, so **every** literal, field key, path, and block in this section is rendered in the **canonical surface** — self-typing constructors (§3.0), fully-qualified paths (§6.2), named comparators (§7.2), labeled-end boolean groups (§7.3), `from`/`into` present (§4.5, §8.1), `reject`/`retract` (never a `withdraw` verb), and `none`/`now`/`today` as the only barewords (§5.6). No template, legend, or example here shows a pre-hardening bare-literal, bare-path, brace-group, `between`, `is_one_of`, or single-line-`transition` surface; **every concrete example here parses under §20**. Lines containing an angle-bracketed **metavariable** (`<kind>`, `<var>`, `<instant>`, `@<kind>:<id>`) or a choice bar `|` are **schematic templates**, not literal tokens: a grammar-valid token is substituted (e.g. `fact`, `f`, `ts(2026-06-20T00:00:00Z)`, `@fact:dubai-residence`). The teaching surfaces below are **generated mechanically in CI** from the shipped JSON Schema and conformance corpus (§21.6), so they can never drift from the grammar.

### 21.1 Why CQL is easy for a model

- **No symbolic operators** — only named comparators (`equals`, `at_least`, `references`). The model never disambiguates `=` versus `==`, never reconstructs operator precedence (§5.2).
- **One sigil per role** — `@` for references, `$` for parameters, bare lower-snake names for variables. The three are distinguishable on sight (§5.3, §5.4).
- **Fixed clause order in `read`** — the model lays clauses down in one sequence (§8.1, §25), never permuted; meaning never depends on order.
- **Every block closes with a labeled `end`** — `end filter`, `end any`, `end read` — so nesting is verified by a local string-match, not by counting (§5.5).
- **Whitespace is parser-inert** — no indentation accounting; a printer applies the single canonical two-space layout (§5, §16.4).
- **Closed vocabularies** — statements, comparators, functions, views, directions, conformance levels are all fixed menus, learned once and reject-on-miss (§5.1, §22).
- **Self-typing literals** — `int(…)`, `dec(…)`, `bool(true)`/`bool(false)`, `date(…)`, `ts(…)`, `dur(…)`, `sym(…)`; strings are `"…"`; the model never guesses whether a token is a number, a date, or vocabulary (§3.0).
- **Fully-qualified paths only** — `f.core.content.subject_ref`, `f.core.confidence`, `f.status.state`; the two universal accessors `f.id` and `f.kind` are the only un-prefixed forms (§6.2). The path the model writes is the path the AST stores; there is no normalization to second-guess.
- **Mutations are governance-shaped** — there is no free-form `UPDATE`/`DELETE`; the model picks from `assert` / `supersede` / `transition` / `reject` / `retract` / `derive` (§9–§13). `reject` and `retract` are non-overlapping and machine-visibly distinct (§11).
- **One canonical way per construct** — no synonyms, no optional tokens, no inferred defaults; a model self-checks a generated statement by round-tripping text → AST → text (§16.4).

### 21.2 Natural-language → CQL: system-prompt template

```
You write Canon Query Language (CQL/1.1) over a Canonbase. Output ONLY a valid
CQL statement — no prose, no code fences.

PRAGMAS
- Line 1 is exactly: %cql 1.1
- If the statement uses now/today/age, or a read omits both travel clauses, or a
  mutation leaves an auto-timestamp unwritten, it is TIME-BEARING: add line 2
    %at ts(<utc-timestamp>)        # the evaluation instant E
  Otherwise add NO %at line.

A READ is, in this fixed clause order:
  read
    from @base:<id>[, @base:<id> …]              # ALWAYS required
    match <kind> as <var>                         # 1+; kinds: entity relation fact
                                                  #   preference episode procedure note (or `any`)
    [ start with @<kind>:<id>[, …] as <var> ]     # traversal seeds
    [ follow relation "<type>" outgoing|incoming|either [as <e>] to <var> ]   # 0+
    [ filter … end filter ]
    [ view effective|canonical|proposed|waiting_room|submitted|pending|rejected|retracted|superseded|all ]   # default effective
    [ valid_at <instant> ]                        # world-truth time travel
    [ recorded_at <instant> ]                     # belief time travel
    [ group by <path>[, …] ]  [ having … end having ]
    [ order by <path|fn> ascending|descending[, …] ]
    [ limit int(<n>) ]  [ offset int(<n>) ]
    [ return <operand> as <alias> … end return ]  # OR: return as canon|json|yaml
  end read

CONDITIONS (inside filter / having / where / assert_that)
- One comparison per line: <left> <comparator> <right>.
  The LEFT operand is a path, a function-call, or a $param — NEVER a literal or
  a reference. Compare to a literal/reference on the RIGHT.
- Sibling lines are AND. Use  all … end all  /  any … end any  /  not … end not
  for explicit AND / OR / NOT. NOR is  not any … end any end not . There is NO
  none-group, NO and/or word, NO braces.
- Comparators (the closed set): equals not_equals greater_than at_least
  less_than at_most contains not_contains starts_with ends_with matches in
  not_in references exists is_none is_not_none.
  Inclusive range = at_least + at_most (NO between). Enum membership = in
  (NO is_one_of). Null test = is_none / is_not_none (NEVER  none equals … ).
- NEVER use =, ==, <, >, !=, &&, ||, !.

PATHS — fully-qualified, rooted at the variable:
  f.core.content.subject_ref, f.core.confidence, f.status.state,
  f.core.temporal.valid_from, f.core.provenance.method, f.id, f.kind.
  Only f.id and f.kind are un-prefixed; everything else is f.core.… or f.status.… .
  No [index] access — use contains / count / any … end any for lists.

VALUES — self-typing:
  Strings "…". Controlled tokens sym(…): sym(resides_in), sym(loves).
  Numbers int(…) / dec(…). Dates date(…). Timestamps ts(…). Durations dur(…).
  Booleans bool(true) / bool(false). References @kind:id. The ONLY barewords are
  none, now, today (now/today never with () ). For user input use $params.

CHANGES (never edit or delete in place)
- New claim:      assert @kind:id … into @base:id end assert
- Replace:        supersede @old with @new … into @base:id end supersede   (or `with new`)
- Advance state:  transition @id to <state> by @agent:x at now into @base:id end transition
- Decline a not-yet-accepted claim:   reject @id … into @base:id end reject
- Withdraw an erroneous recorded claim: retract @id … into @base:id end retract
- A fact that STOPPED being true: supersede it with a successor that sets valid_to.
- Reason to new knowledge: derive … source … end source … produce … end derive .

Produce the single best CQL for the question. Do not ask questions.
```

### 21.3 Few-shot: NL → CQL

**User:** "Which preferences does Freddy feel strongly positive about? Show the topic and strength, strongest first."

**Assistant (CQL):**

```
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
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

**User:** "We learned Freddy moved from JLT to Marina on 2026-06-01. Record that without losing history."

**Assistant (CQL):**

```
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

### 21.4 Validation / explanation: system-prompt template

```
You validate and explain Canon Query Language (CQL/1.1). Given a statement, do
whichever the user asks.

VALIDATE — return a JSON array of problems, each:
  { "code": "<the exact §17 code, e.g. syntax.left_operand_restricted>",
    "class": "<lex|syntax|reference|binding|type|capability|governance|duplicate|temporal|limit_exceeded|version>",
    "location": "<clause or token>",
    "message": "<what is wrong and the fix>" }
  Return [] if the statement is valid. Common faults to catch:
    - a symbolic operator (= < > !=) instead of a named comparator (lex.symbolic_operator)
    - a literal or reference in the LEFT operand position (syntax.left_operand_restricted)
    - a non-fully-qualified path, e.g. f.confidence (binding.fully_qualified_required)
    - between / is_one_of / a none-group / and / or  (syntax.unexpected_token)
    - a bare  transition … to rejected  (governance.illegal_transition — use reject/retract)
    - a mutation missing  into @base:id  (binding / reference)
    - a time-bearing module missing %at  (temporal.evaluation_instant_required)
    - an aggregate outside return/having (binding.aggregate_misplaced)
    - a return shape combined with a return-item list (syntax.return_shape_with_items)

EXPLAIN — describe in one short paragraph: what records it binds, how it filters
or traverses, which view and which time axes, and what it returns or changes.

NORMALIZE — emit the canonical text (§16.4): materialized defaults explicit
(view effective, the resolved valid_at/recorded_at, return as canon), commutative
group children sorted, labeled end on every block; the meaning MUST be identical.
```

### 21.5 Do / don't

- **Do** pick the mutation that matches intent: `supersede` to replace, `reject` to decline a not-yet-accepted claim, `retract` to withdraw an erroneous recorded one, `transition` to advance governance, `derive` to infer. **Don't** look for an `update`, `delete`, or `withdraw` — there is none.
- **Do** put the path / function / `$param` on the **left** of a comparison and the literal / reference on the **right**. **Don't** write `int(5) equals f.core.x` or `none equals f.core.x` — use `f.core.x equals int(5)` and `f.core.x is_none`.
- **Do** write fully-qualified paths (`f.core.content.subject_ref`). **Don't** abbreviate to `f.subject_ref` or `f.confidence`.
- **Do** state the `%at` instant whenever the module is time-bearing, and omit it otherwise. **Don't** read an ambient clock — `now`/`today` resolve to the declared `E`.
- **Do** use `valid_at` for world-truth-at-a-time and `recorded_at` for belief-at-a-time. **Don't** conflate the two axes.
- **Do** put one comparison per line and lean on AND-by-default; use `all`/`any`/`not` groups for explicit logic. **Don't** nest `all … end all` around a single flat conjunction, and don't reach for a `none`-group (NOR is `not any … end any end not`).
- **Do** parameterize anything user-supplied with `$params`. **Don't** concatenate user text into a statement (§18.1).

### 21.6 The SKILLS.md operational companion

This specification ships with a **combined** operational guide, **`SKILLS.md`**, shared with CNL/1.1, that packages the §21.2–§21.4 CQL templates and the CNL authoring templates, the few-shot corpora, and worked repair recipes for direct use in an agent's system prompt. `SKILLS.md` is the **operational companion**; this specification is **authoritative**. The relationship is fixed and non-negotiable:

- **The spec wins on conflict.** Where `SKILLS.md` and this specification disagree on any surface rule, literal form, field key, path shape, vocabulary, comparator, or error behavior, **this specification governs** and `SKILLS.md` is in error and **MUST** be corrected. `SKILLS.md` adds no normative force and introduces no construct, keyword, literal, comparator, or relaxation not defined here.
- **It is version-pinned.** `SKILLS.md` names the CQL **version** (`%cql 1.1`) and the CLC digest pin (§3.1) it is generated against, and an agent **MUST** use the `SKILLS.md` whose pinned version matches the `%cql` version it is authoring. A `SKILLS.md` pinned to a different major version **MUST NOT** be used to author or validate a statement of this major version (§4.2, §20). Because `SKILLS.md` is combined, it carries both the CNL `%canon` pin and the CQL `%cql` + CLC-digest pin, and an agent matches each surface to its own pin.
- **It is generated, not hand-written.** Like the §21.2–§21.4 templates and the §22 quick reference, `SKILLS.md` is **generated mechanically in CI** from the shipped JSON Schema and conformance corpus, so its templates can never drift from the grammar. A change to the surface this specification freezes regenerates `SKILLS.md`; `SKILLS.md` is never edited to introduce a surface the grammar rejects.

## 22. Appendix A — Reserved words

This appendix lists the **complete, closed** reserved vocabulary of CQL/1.1. It is the single authoritative enumeration; §5.1 (the keyword set), §5.4 (the context-free identifier categories), and §20 (the grammar) state the **same** set, and the three surfaces agree. A token outside this closed set that appears in a keyword, comparator, function, or closed-enumeration position is a defined rejection (§17); a model and a cheap validator reject an out-of-vocabulary word against this list.

Every reserved word is **lowercase**, whole-word, and space-delimited. A reserved word **MUST NOT** be used as a variable name, a return alias, or a map key (`binding.reserved_word_identifier`). Quoting a word as a string (`"match"`) always makes it a string value; placing a reserved word **after a `.`** makes it an ordinary field/map-key segment (§5.4) — the bar applies only to the **bare root/variable/alias/key** position.

```
Statements:    read  assert  supersede  transition  reject  retract  derive  validate

Clauses:       from  into  match  start  with  follow  relation  to  source  filter
               view  valid_at  recorded_at  group  by  having  order  ascending
               descending  limit  offset  return  as  produce  using  rule  new
               at  reason  conformance  check  where  assert_that  message  severity

Boolean groups: all  any  not  end

Comparators:   equals  not_equals  greater_than  at_least  less_than  at_most
               contains  not_contains  starts_with  ends_with  matches  references
               in  not_in  exists  is_none  is_not_none

Barewords:     none  now  today

Host binding:  self

Conformance:   core  governed  strict

Views:         effective  canonical  proposed  waiting_room  submitted  pending
               rejected  retracted  superseded  all

Lifecycle:     submitted  waiting_room  proposed  canonical  rejected  retracted
               superseded

Directions:    outgoing  incoming  either

Return shapes: canon  json  yaml  distinct

Severities:    error  warning

Functions:     count  count_distinct  sum  avg  min  max  any_true  all_true
               collect  year  month  day  date_of  age  duration_between  lower
               upper  length  concat  substring  resolve  exists_path  degree
               round  abs

Value-position constructors:   int  dec  bool  date  ts  dur  sym
Schema-position constructors:  enum  ref  list  map

Sigils:        @ (reference)   $ (parameter)
```

**Notes on the closed set (the deliberate inclusions and exclusions).**

- **`conformance` is a keyword**: the `validate` strictness selector is `at conformance <core|governed|strict>` (§14), reusing the CNL data-conformance levels (CNL §2.1). The closed production is `conformance-val = "core" | "governed" | "strict"`.
- **There is no `level` keyword**: its only former use — the validate strictness selector — is the `conformance` keyword above. `level` is **not** reserved and has no production.
- **There is no `of` keyword** (pruned to reachable keywords): its only former use — the pre-hardening `as of valid` / `as recorded` travel clauses — was renamed to the first-token-distinct openers `valid_at` / `recorded_at` (§6.5). `of` therefore has **zero** productions in §20 and is **not** reserved; it is excluded here as an unreachable orphan. (This list is pruned to the keywords §20 actually reaches; `of` is the one clause word the rename left without a production.)
- **There is no `and` and no `or` keyword**: after the inline-boolean and `between` productions were removed, the connectives `and`/`or` have zero remaining productions. Boolean logic is carried **entirely** by the `all` / `any` / `not` group blocks (§7.3). `and`/`or` are **not** reserved and have no production.
- **There is no `none`-group**: `none` is reserved **only** as the bare null literal (consumed from the CLC, CNL §4.2); it is **not** a boolean group-head. The group heads are exactly `all` / `any` / `not`. NOR is `not any … end any end not`.
- **There is no `is_one_of` comparator**: symbol-enum membership is written with `in` over a list of `sym(…)` constructors (§7.2). `is_one_of` is **not** reserved and has no production.
- **There is no `between` comparator**: an inclusive range is `at_least` together with `at_most` (§7.2). `between` is **not** reserved and has no production.
- **`now` / `today` are barewords, never functions** (§5.6): they name the evaluation instant `E` and are **never** written with `()` — `now()` / `today()` are rejected (`syntax`). The complete bareword set is exactly `{ none, now, today }`.
- **`true` / `false` are not reserved words and not barewords**: a boolean value is `bool(true)` / `bool(false)`; `true`/`false` survive only as the canonical argument token *inside* `bool(…)` (a CLC literal token, not a CQL surface word).
- **`self` is a reserved host binding**, not a variable: it is host-introduced in exactly an embedded CNL `check:` condition and a `validate check rule` body (§5.4, §18.2); used elsewhere it is `binding.self_out_of_scope` (§17). A post-dot `self` and a quoted `"self"` are an ordinary segment / string.
- **The constructor names are reserved as identifiers**: the value-position scalar constructors `int`/`dec`/`bool`/`date`/`ts`/`dur`/`sym` and the schema-position type-expression constructors `enum`/`ref`/`list`/`map` (both consumed from the CLC, CNL §4.2.1–§4.2.2) MUST NOT be used as a variable, alias, or map key. A bare such name immediately followed by `(` is a constructor/type-expression head decided by which closed name it is (the value/schema fence is positional and locally decidable, §3.0); a value-position `enum()`/`ref()`/`list()`/`map()` or a schema-position `int()`/`dec()`/… is `type.value_schema_position` (§17). After a `.` such a name is an ordinary field/map-key segment.
- **The function names are reserved as identifiers**: a bare function name immediately followed by `(` is a function call (§7.4); after a `.` it is an ordinary segment; elsewhere as a bare root/variable/alias/key it is `binding.reserved_word_identifier`.
- **The closed enumeration values are reserved words** in their slots: the views, lifecycle states, directions, return shapes, severities, and conformance levels are closed alternations; a value outside a menu is a `syntax` error at that slot (§17).

This single closed set, plus the closed CLC literal vocabulary (scalar constructors, strings, `none`, lists, maps, references — defined once in the CLC, §3.0), is the **entire** structural vocabulary of CQL/1.1. The set is **closed and frozen for the major version** (§4.2): a new keyword requires a minor-or-major version bump and never arrives through a Composition or a host extension.

## 23. Appendix B — Function catalog (total signatures and semantics)

The CQL/1.1 function catalog is **closed and finite**: there are no user-defined functions, no loops, no recursion, no assignment, and no control flow (§7.4). Every function is **pure and side-effect-free** — no I/O, no clock read (temporal functions measure against the pinned evaluation instant `E`, §6.6), no mutation. Every function and aggregate is **total**: every well-formed call has exactly **one** defined result — including the empty-input case, the out-of-range case, the mixed-type case, and the `none`-argument case — or exactly **one** named §17 error. This appendix pins each result and each rejection; the normative home of the detailed semantics is §7.4 (functions), §7.5 (the none-operand rule), and §7.6 (the graph functions), which this appendix restates in catalog form without divergence.

A function call is a closed function name immediately followed by `(`, arguments comma-separated, no trailing comma (§7.4). The catalog partitions into **aggregates** (B.1) and **scalar functions** (B.2); the numeric, rounding, none-argument, and determinism rules common to both are B.3.

### 23.1 Aggregates

An aggregate operates over a **binding group** (§8.5): the rows of a `group by` partition, or the whole result set when there is no `group by` (one group). Aggregates **skip `none` inputs** (a `none`-valued path contributes no element). An aggregate MAY appear **only** in a `return` item or a `having` body (§7.4.4); elsewhere it is `binding.aggregate_misplaced`. For a group of `m` non-`none` inputs:

| Aggregate | Signature | Returns | `m ≥ 1` result | Empty case (`m = 0`) |
|---|---|---|---|---|
| `count(x)` | any → `int` | `int` | count of bound rows (`count(v)` over a binding variable counts the group's rows; `count(p)` over a path counts rows whose `p` is non-`none`) | `int(0)` |
| `count_distinct(x)` | any → `int` | `int` | count of distinct values of `x` under CLC canonical equality (NFC for strings, §7.4.5) | `int(0)` |
| `sum(x)` | numeric → `int`/`dec` | `int` if all inputs `int`, else `dec` | the numeric sum (exact, arbitrary-precision) | `int(0)` |
| `avg(x)` | numeric → `dec` | `dec` | the exact `dec` quotient `sum/m` when it terminates, else half-to-even rounded to **34 significant decimal digits** (the CQL computed-`dec` precision, B.3), a finite canonical `dec` | `none` |
| `min(x)` | ordered → same/common | the input type (`dec` for an `int`/`dec` mix; `date` for a pure-`date` group; `ts` for a pure-`ts` group) | the minimum under the ordered comparison; all non-`none` inputs MUST share one ordered aggregation domain — `{int,dec}`, `date`, `ts`, or `dur` (`date` and `ts` are **separate** aggregation domains; a `{date,ts}` mix is `type.function_type`, B.3) | `none` |
| `max(x)` | ordered → same/common | the input type (`dec` for an `int`/`dec` mix; `date` for a pure-`date` group; `ts` for a pure-`ts` group) | the maximum under the ordered comparison; all non-`none` inputs MUST share one ordered aggregation domain — `{int,dec}`, `date`, `ts`, or `dur` (`date` and `ts` are **separate** aggregation domains; a `{date,ts}` mix is `type.function_type`, B.3) | `none` |
| `any_true(b)` | `bool` → `bool` | `bool` | `bool(true)` iff at least one input is `bool(true)` | `bool(false)` |
| `all_true(b)` | `bool` → `bool` | `bool` | `bool(true)` iff every input is `bool(true)` | `bool(true)` (vacuous truth) |
| `collect(x)` | any → `list` | `list` | a `list` of the inputs in the §16.2 collect order (ascending total order over each element's canonical serialization; duplicates preserved) | `[]` (empty list) |

The empty-group result of **every** aggregate is a defined value (a `count` of `int(0)`, an `avg` of `none`, a `collect` of `[]`, and so on) — never an error and never an absent result; each empty-group case is a positive conformance example (§19). `sum(x)` or `avg(x)` over a non-numeric input is `type.function_type`. **`min(x)` / `max(x)` require all non-`none` inputs to share one ordered aggregation domain** (`{int, dec}` | `date` | `ts` | `dur`); for **aggregation** `date` and `ts` are **separate** domains, so a `{date, ts}` mix is `type.function_type` — there is **no** mixed-temporal min/max and therefore **no** ambiguous result type (a pure-`date` group returns `date`, a pure-`ts` group returns `ts`). A non-ordered input type (`string`, `sym`, `bool`, `reference`) or any cross-domain mix (including `date`+`ts`) is `type.function_type` (strings are **not** ordered, §7.4.5 — no code-point fallback). The `min`/`max` common-type rule (the `int`/`dec` mix promotes to `dec`; the separate temporal aggregation domains) and the `collect` ordering are B.3.

### 23.2 Scalar functions

Each scalar function is **total over its domain**. A `none` argument to **any** scalar function **except** the three none-handling graph functions (`resolve`, `exists_path`, `degree`) is `type.function_type` — guard with `exists` / `is_none` (§7.5). The **`node`** operand of `exists_path` / `degree` is the §7.6 subset of `operand` that denotes an in-base record — a `reference`, a `resolve(…)` result, or a `bound-var`; any other operand category there is `type.function_type` (§7.6).

**Argument-count (arity) rule.** Each catalog function has a fixed signature, and a call with any other argument count is `type.function_arity` (§7.4) — distinct from `function_domain` (a wrong **value** at the right count). The single-argument functions (`count`, `count_distinct`, `sum`, `avg`, `min`, `max`, `any_true`, `all_true`, `collect`, `year`, `month`, `day`, `date_of`, `age`, `lower`, `upper`, `length`, `round`, `abs`, `resolve`) take **exactly 1**; `duration_between` and `degree` take **exactly 2** (`degree`'s `dir` is mandatory); `substring` and `exists_path` take **exactly 3**; `concat` takes **2 or more**. The lone count-shaped **value** rule that stays `function_domain` is `concat` with fewer than two arguments.

| Function | Signature | Returns | Semantics and edge cases |
|---|---|---|---|
| `year(t)` | `date`/`ts` → `int` | `int` | the UTC calendar year; argument not `date`/`ts` → `type.function_type` |
| `month(t)` | `date`/`ts` → `int` | `int` | the UTC calendar month `1..12`; argument not `date`/`ts` → `type.function_type` |
| `day(t)` | `date`/`ts` → `int` | `int` | the UTC calendar day-of-month; argument not `date`/`ts` → `type.function_type` |
| `date_of(t)` | `ts` → `date` | `date` | the UTC date of `t` (time dropped); argument not `ts` → `type.function_type` |
| `age(t)` | `date`/`ts` → `int` | `int` | the count of **completed `(month, day)` anniversaries** of `t`'s UTC date at or before `E`'s UTC date (§6.6), **signed**: a future `t` yields a **negative** `age`; `t` equal to `E`'s date yields `int(0)`. **Anniversary rule (pinned):** `age` is anniversary-based (never `365.25`-based); an anniversary is *completed* when `E`'s UTC `(month, day)` is at or after `t`'s UTC `(month, day)` in the same UTC year-difference; a **Feb-29** anchor `t` completes its anniversary on **Mar-1** of a non-leap `E`-year (so a person born Feb-29 ages on Mar-1 in common years). Argument not `date`/`ts` → `type.function_type`. |
| `duration_between(a, b)` | (`date`/`ts`, `date`/`ts`) → `dur` | `dur` | the **signed pure-seconds** duration from `a` to `b`: the **exact UTC-instant difference** (a `date` operand taken at `T00:00:00Z`, a `ts` normalized to UTC) projected to the **single canonical `dur(PTnS)`** form — a count of seconds, negative if `b` precedes `a`. This eliminates all calendar-decomposition ambiguity (no `Y`/`M`/`D` designators, which CNL forbids carrying across, CNL §4.2.3): the result is uniquely determined and matches the seconds-based `dur` equality. Either argument not `date`/`ts` → `type.function_type`. |
| `lower(s)` | `string` → `string` | `string` | locale-**independent** full Unicode default case mapping (Turkish/Azeri tailoring forbidden), output re-NFC (§7.4.5); argument not `string` → `type.function_type` |
| `upper(s)` | `string` → `string` | `string` | locale-**independent** full Unicode default case mapping, output re-NFC; argument not `string` → `type.function_type` |
| `length(x)` | `string`/`list` → `int` | `int` | code-point count of a string (NFC scalar values) or element count of a list; argument not `string`/`list` → `type.function_type` |
| `concat(a, b, …)` | (`string`, `string`, …) ≥ 2 → `string` | `string` | concatenation, output re-NFC, **no coercion** (every argument MUST be a `string`); fewer than 2 arguments → `type.function_domain`; any argument not `string` → `type.function_type` |
| `substring(s, start, len)` | (`string`, `int`, `int`) → `string` | `string` | the code-point substring of `s` of length `len` from 1-based code-point position `start` (NFC code points); `start < int(1)` or `len < int(0)` → `type.function_domain`; a range past the end is **clamped** to the end (a shorter or empty string — not an error); argument types wrong → `type.function_type` |
| `round(x)` | `int`/`dec` → `int` | `int` | half-to-even (banker's) rounding to the nearest integer (B.3); argument not numeric → `type.function_type` |
| `abs(x)` | `int`/`dec` → same type | same as input | magnitude, type preserved (`int`→`int`, `dec`→`dec`, B.3); argument not numeric → `type.function_type` |
| `resolve(ref)` | `reference` → record \| `none` | a record or `none` | the in-base record `ref` resolves to, as a navigable value (so `resolve(@plan:x).core.content.goal` reads through it); **none-tolerant, no I/O**: `resolve(<non-reference>)` → `type.function_type`; `resolve(none)` → `none`; a dangling Canon-kind reference → `none`; `resolve(@external:…)` and any origin-namespace reference → `none` (§7.6, §18.5) |
| `exists_path(a, b, t)` | (node, node, `string`) → `bool` | `bool` | **transitive** multi-hop reachability: `bool(true)` iff a path of length ≥ 1 runs from `a` to `b` over `relation` edges whose `core.content.type` equals the symbol named by `t`; bounded BFS with a visited-set, terminating by construction. **Undirected edges (keyed off `directed`, §8.3):** a `directed: bool(true)` edge is traversable only `from`→`to`; a `directed: bool(false)` edge in **both** directions (symmetric, as `follow … either`). **No reflexivity** (`exists_path(a, a, t)` is true only via a real length-≥1 cycle; an undirected single edge `a—b` does **not** make it true). **None-tolerant**: `a` or `b` `none`/unresolved → `bool(false)`; third argument not `string` → `type.function_type`; per-call bound exceeded → `limit_exceeded.exists_path` (§7.6, §17.3) |
| `degree(node, dir)` | (node, `direction`) → `int` | `int` | the count of `relation` edges incident to `node` in direction `dir` — the closed `direction` operand `outgoing`/`incoming`/`either` (§7.4.3, §7.1; a non-direction value is `type.function_type`, not a syntax error). `dir` is **mandatory** (exactly 2 arguments — a one-argument `degree(node)` is `type.function_arity`, §23.2 arity rule). **Undirected edges (keyed off `directed`, §8.3):** a `directed: bool(true)` edge contributes to `outgoing` at its `from` and to `incoming` at its `to`; a `directed: bool(false)` edge contributes to **both** at **each** endpoint, and under `dir = either` each incident edge counts **exactly once** (the de-duplicated incident-edge set), so one undirected edge adds **1** to `degree(node, either)`, not 2 (a self-loop counts once under `either`). `degree(none, <dir>)` / `degree(<unresolved>, <dir>)` is a **`type.function_type`** error — **not** a silent `int(0)` (a missing node is not a degree-zero node, §7.6); per-call edge bound exceeded → `limit_exceeded.degree` |

### 23.3 Numeric model, none-arguments, ordering, and determinism

**Numeric and rounding model.** `int` and `dec` are **distinct** CLC types (§3.0): `int(1)` is **not** `equals` `dec(1.0)`. The ordered comparators across an `int`/`dec` mix are the **exact arbitrary-precision** numeric comparison — the **sole** cross-type numeric comparison; no other category mixes (a number versus a `date`/`ts`/`dur`/string is `type.comparator_domain`). `round(x)` rounds half-to-even and returns `int`; `abs(x)` preserves the input type. For `min`/`max`/`sum` over an `int`/`dec` mix the **common type is `dec`** (any `dec` input promotes the result); `sum` over all-`int` inputs returns `int`; `avg` always returns `dec`. There is **no** IEEE-754 floating point at any stage (§3.0).

**Temporal aggregation domains are separate.** For **aggregation** (`min` / `max`), `date` and `ts` are **separate** ordered domains, **not** a shared `{date, ts}` domain: a group mixing `date` and `ts` inputs is `type.function_type`, so a pure-`date` group returns a `date` and a pure-`ts` group returns a `ts`, with no ambiguous result type and no widening. This is **narrower** than the §7.2 *comparator* domain, where a `date` widens to `T00:00:00Z` to cross-compare with a `ts` (§6.5) — comparison widens, aggregation does not.

**The CQL computed-`dec` precision (pinned).** The CLC defines `dec` as an **arbitrary-precision** `(coefficient, scale)` value with **unbounded** precision and pins **no** rounding scale (CNL §4.2.3); a literal `dec` therefore has whatever scale it is written with. A **computed** `dec` whose exact value does **not** terminate (a non-terminating quotient) cannot be represented at unbounded precision, so CQL pins one normative precision for every computed non-terminating `dec` result: **34 significant decimal digits, rounded half-to-even (banker's rounding)**, yielding a single finite canonical `dec`. This constant (34) is the **sole** rounding target for any non-terminating computed `dec` in CQL — there is no other; it is stated here once and referenced wherever a computed `dec` may not terminate (`avg`, §7.4.2). A *terminating* exact quotient is returned **exactly** (no rounding), at its own natural scale. Two conformant processors therefore converge byte-for-byte on every computed `dec`.

**`avg` precision (worked).** `avg` returns the exact `dec` quotient `sum/m` when that quotient terminates; when it does not, `avg` returns the quotient rounded **half-to-even to 34 significant decimal digits** (the constant above), yielding a finite canonical `dec`. Worked: `avg([ int(1), int(0), int(0) ])` is `sum/m = int(1)/int(3)`, which does not terminate, so the result is the single finite canonical `dec(0.3333333333333333333333333333333333)` — 34 threes after the point; for `1/3`, which has **no** integer part, the 34 significant digits **equal** 34 fraction digits — never a float and never an error. The rule is **significant** digits, not scale-34: for a quotient **with** an integer part the two readings diverge, and the significant-digit rule binds. Second worked example: `avg([ int(10), int(0), int(0) ])` is `int(10)/int(3) = dec(3.333333333333333333333333333333333)` with exactly **33** fraction threes — the leading `3` before the point consumes one of the 34 significant digits, so the scale is 33, not 34. (Verified: `0.333…` = 34 threes; `3.333…` = 33 fraction threes; both carry 34 significant digits.)

**The none-argument rule (B.3 preamble).** Navigating a missing optional field yields `none` (§7.1) — never an error. But passing `none` **as an argument** is `type.function_type` for **every** scalar, string, temporal, or numeric function (guard with `exists` / `is_none`). The **three graph functions** — `resolve`, `exists_path`, `degree` — are the closed, enumerated exception: each has a **defined per-function `none` behavior** (not a uniform "returns a value"): `resolve(none)` → `none`, `exists_path(none, …)` → `bool(false)`, and `degree(none, <dir>)` → `type.function_type` by the stated missing-node convention (a missing node is not a degree-zero node, §7.6). So `resolve` and `exists_path` **absorb** `none` into a defined value while `degree` **errors** on it; this enumeration is closed and no other function has any defined `none` behavior.

**`collect` ordering.** A `collect(…)` result array serializes its elements in **ascending total order** over each element's canonical serialization (§15.2, §16.2 case 1), duplicates preserved — so a `collect` result is byte-deterministic regardless of the order rows were visited. This is the one array-ordering carve-out from document order (§16.2); the commutative boolean-group child arrays sort by canonical-JSON bytes (case 2), and every other array preserves document order (case 3).

**Graph-function bounds (shared budget).** `resolve` / `exists_path` / `degree` are routed through the **one** generic `function-call` production (no parallel productions, so no reduce/reduce conflict, §7.6); arity is enforced by the §17 arity rules, not by the grammar. They share a per-statement **de-duplicated** node budget (100000, §17.3) computed over the node set `V` visited across all `follow` steps and all graph-fn calls of the statement — a **set** size, order-independent — plus the per-call bounds (`exists_path` path length 64 and nodes 10000; `degree` edges 10000). Exceeding any is `limit_exceeded` (§17.3). Each terminates by construction (finite graph plus visited-set).

**Determinism and the corpus obligation.** Every function and aggregate result is byte-deterministic within the §15.3 evaluation envelope (fixed canonical text, base snapshot, parameter map, `E`, and configured limits). The conformance corpus (§19) carries, for **every** function and aggregate, **one positive and one negative** example, each annotated with its result or its exact §17 error code; the empty-group result of each aggregate is a positive example.

## 24. Appendix C — Comparator catalog (semantics)

A **comparison** pairs a **left operand** — restricted to a `path`, a `function-call`, or a `parameter` (never a literal or a reference, §7.1) — with a **named** comparator drawn from this **closed, finite** catalog, and (for binary and list comparators) a right operand. There are **no symbolic operators** anywhere in CQL: no `=`, `==`, `!=`, `<`, `>`, `<=`, `>=`, `&&`, `||`, `!` (§5.2). The catalog is partitioned by **arity** into three disjoint groups — binary, unary, list — and the arity is decidable from the comparator token alone (§7.2). This appendix restates the §7.2 catalog in reference form; §7.2 is the normative home.

| Comparator | Arity | Applies to (left / right) | True when |
|---|---|---|---|
| `equals` | binary | any / any | the two values are data-equal under the CLC canonical-JSON equality (§16.2, CNL §13.4). `int` and `dec` are distinct types: `int(1)` is **not** `equals` `dec(1.0)`. Likewise a `date` is **never** `equals` a `ts`, even when order-equal under the ordered comparators: their canonical projections are distinct byte sequences (a date string vs a UTC timestamp string, §16.1), so `equals` is type-aware; to compare a `ts` to a `date` by day, project with `date_of(...)` first. References are equal iff they are identical under the CNL §13.4 rule 7 canonical reference identity (self-base normalized to `@ns:id` per CNL §6.1, cross-base preserved as `@base::ns:id`), which yields exactly the intended cross-base-aware equivalence. |
| `not_equals` | binary | any / any | the negation of `equals`. |
| `greater_than` | binary | ordered / ordered | strict order. Ordered domains: `int`/`dec` (a mixed `int`/`dec` comparison is the exact arbitrary-precision comparison, §23.3); `date`/`ts` (a `date` widens to `T00:00:00Z`, a `ts` normalizes to UTC, §6.5); `dur`. **Strings are not ordered** (a string operand → `type.comparator_domain`). |
| `at_least` | binary | ordered / ordered | non-strict order (`greater_than` or `equals`); same domains and type rule as `greater_than`. |
| `less_than` | binary | ordered / ordered | strict order, the converse of `greater_than`. |
| `at_most` | binary | ordered / ordered | non-strict order, the converse of `at_least`. An inclusive range is `x at_least <lo>` together with `x at_most <hi>` — there is **no** `between`. |
| `contains` | binary | string→string, list→any | `s contains t`: `t` is a contiguous NFC-code-point substring of string `s`. `l contains x`: `x` is data-equal to some element of list `l`. The left category fixes which; any other left category → `type.comparator_domain`. |
| `not_contains` | binary | string→string, list→any | the negation of `contains`, same domains. |
| `starts_with` | binary | string / string | `s starts_with p`: string `s` has `p` as an NFC-code-point prefix. |
| `ends_with` | binary | string / string | `s ends_with p`: string `s` has `p` as an NFC-code-point suffix. |
| `matches` | binary | string / string | `s matches r`: the **whole** of string `s` matches the regular expression `r`, a string literal **or** a `$param` bound to a string, in the bounded RE2-subset of §18.3 (linear-time, no backreferences, no lookaround), over NFC code points with ASCII-pinned `\d`/`\w`/`\s` and the forbidden constructs `(?i)` and `\p{…}`. The subset is enforced at compile time **identically** at the literal site or at param-bind time; a forbidden bound regex is `type.parameter_regex` (§17.2, §18.3). |
| `references` | binary | path (to a ref) / reference | `r references @ns:id`: the reference value at the left **path** resolves to the same target as the right reference, under the CNL §13.4 rule 7 canonical reference identity (self-base normalized to `@ns:id` per CNL §6.1, cross-base preserved as `@base::ns:id`), which yields exactly the intended cross-base-aware equivalence. The left is always a path (§7.1). |
| `in` | list | any / list | `x in [ … ]`: `x` is data-equal to some element of the right list. The right operand is a `list` literal or a `$param` bound to a list. **Symbol-enum membership uses `in`**: `p.core.content.polarity in [ sym(loves), sym(likes) ]` (there is no `is_one_of`). |
| `not_in` | list | any / list | the negation of `in`, same domains. |
| `exists` | unary | path | the left path resolves to a present, non-`none` value. |
| `is_none` | unary | path | the left path is absent (navigated into a missing optional field) or resolves to `none`; the negation of `is_not_none`. |
| `is_not_none` | unary | path | the left path is present and not `none`; the negation of `is_none`. |

**There are no other comparators and no symbolic operators.** In particular:

- **No `between`**: an inclusive range is `at_least` together with `at_most`.
- **No `is_one_of`**: symbol-enum membership is `in` over a list of `sym(…)` constructors.
- **No null-test on the left literal**: a null test is the unary `is_none` / `is_not_none` over a path; `none equals <path>` is rejected (`syntax.left_operand_restricted`, §7.1).

**Type rules.** A comparator applied to an incompatible operand category is `type.comparator_domain`; a comparator applied with the wrong arity (a unary comparator given a right operand; a list comparator given a non-list right operand) is `type.comparator_arity` (§7.2). A **mixed `int`/`dec`** comparison is the exact arbitrary-precision comparison (the sole cross-type numeric comparison, §23.3); any **other** mixed-category comparison (a number versus a `date`/`ts`/`dur`/string, a `date`/`ts` versus a `dur`/string) is `type.comparator_domain`. A `none` operand on either side of any comparator **other than** `exists`/`is_none`/`is_not_none` is `type.none_operand` (§7.5) — never a silently-`false` comparison; guard with `is_none`/`is_not_none`.

**Boolean composition is not in this catalog.** A comparison is a boolean **atom**; atoms are composed only by the labeled-end groups `all` / `any` / `not` (§7.3), never by an `and`/`or` word (there is none) and never by a symbolic operator. There is no `none`-group (NOR is `not any … end any end not`).

## 25. Appendix D — `read` clause-order cheat-sheet

The `read` clauses appear in **one** fixed canonical order (§8.1, §20.4); a clause out of order, or a clause appearing twice, is a `syntax.unexpected_token` rejection (§17). Every line below is a conformant, parse-valid surface: fully-qualified paths (§6.2), constructor literals (§3.0), named comparators (§7.2), the time-travel openers `valid_at` / `recorded_at`, and `from` always present (§4.5). Lines containing an angle-bracketed metavariable (`<kind>`, `<var>`, `<instant>`) or a choice bar `|` are schematic; a grammar-valid token is substituted.

```
read
  from        @base:<id>[, @base:<id> …]                 # REQUIRED; 1+ base references (no elision)
  match       <kind|<kind>,<kind>…|any> as <var>          # 1+ (or one start with); binds records by kind
  start with  @<kind>:<id>[, …] as <var>                  # optional; traversal seeds
  follow relation "<type>" outgoing|incoming|either [as <e>] to <var>   # 0+; one step per line
  filter      … end filter                                # optional; siblings AND; all/any/not groups
  view        effective|canonical|proposed|waiting_room|submitted|pending|rejected|retracted|superseded|all   # default effective
  valid_at    <instant>                                   # world-truth (valid-time) travel
  recorded_at <instant>                                   # belief (transaction-time) travel
  group by    <path>[, …]
  having      … end having                                # post-aggregate; siblings AND
  order by    <path|fn> ascending|descending[, …]
  limit       int(<n>)
  offset      int(<n>)
  return      <operand> as <alias> … end return           # OR: return [distinct] / return as canon|json|yaml
end read
```

**Clause notes (the load-bearing distinctions).**

- **`from` is always required** (§4.5): there is no single-base elision. A `read` names every base it reads, comma-separated; a cross-base read lists each base. A mutation's write destination is the **separate** required `into @base:<id>` clause (§4.5, §8 mutations), never `from`.
- **At least one binding**: a `read` MUST carry at least one `match … as <var>` **or** the single `start with … as <var>`; zero bindings is `binding.empty_read_binding`.
- **`valid_at <instant>` is world-truth time travel**: it keeps records whose claim was true in the world at `<instant>` (`core.temporal.valid_from at_most <instant>` and the validity interval open at `<instant>`, §6.5). **`recorded_at <instant>` is belief time travel**: it reconstructs what the base knew at `<instant>` (records `recorded_at at_most <instant>`, not yet superseded as of `<instant>`, §6.5). The two openers are first-token-distinct, so a single token classifies the axis; both MAY appear (the full bi-temporal query). With **neither** present, the read evaluates at valid-time `E` and transaction-time `E` (§6.6), which makes the module **time-bearing** (it requires the `%at ts(<utc>)` pragma, §4.6).
- **`<instant>`** is a `date(…)` / `ts(…)` literal, the bareword `now` or `today` (§5.6), or a `$param` (§5.3). A `date` instant widens to `T00:00:00Z`; a `ts` normalizes to UTC (§6.5). A non-instant operand (e.g. a bare string) is `temporal.malformed_instant`.
- **`view` selects scope before filtering** (§6.4); an omitted `view` normalizes to the explicit `view effective` in the canonical AST, so omitted and explicit surfaces are byte-identical. The menu is exactly the ten names above; there is no combined "withdrawn" view (`rejected` and `retracted` are distinct).
- **`limit` / `offset` counts are constructor-tagged**: `limit int(20)`, `offset int(40)` — a bare `limit 20` is a `syntax.noncanonical_literal` (a bare number is never a value, §3.0). A `$param` is also admitted (`limit $top`).
- **`return` is shape-XOR-items**: either a `return as canon|json|yaml` shape **or** a `return <operand> as <alias> …` item list — never both (`syntax.return_shape_with_items`). Every table item carries a mandatory unique `as` alias. A bare `read` with no `return` normalizes to `return as canon`.
- **Aggregate placement**: an aggregate (`count`, `sum`, `collect`, …) appears only in a `return` item or a `having` body (§7.4.4); a non-aggregated `return` path over a `group by` MUST appear in the `group by` list (§8.5).

**A worked, fully-explicit `read` using every position** (time-bearing — it omits no construct that would force a default away from `E`, so it carries `%at`):

```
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

## 26. Appendix E — Media types and file conventions

CQL ships **exactly one authored surface** — the `.cql` text form, whose single canonical rendering is the canonical CQL text of §16.4 — and one machine substrate, the canonical AST (the canonical JSON of §16.2). The media types and extensions below reflect that: the `.cql` text is the only form a human or model authors; the AST JSON is emitted and read by tools, never authored.

### 26.1 Media types and extensions

| Form | Extension | Media type | Authored? |
|---|---|---|---|
| CQL text (a module, §4) | `.cql` | `application/vnd.canon-query+text` | **Yes** — the sole authored surface |
| CQL canonical AST (the §16.2 canonical JSON) | `.cql.json` | `application/vnd.canon-query+json` | No — the diff/equality/seal substrate of the query; machine-emitted |

- The `.cql` **text** form is the only form an author or model writes. A producer emits it in its single canonical CQL text form (§16.4); a module is canonical iff it is byte-identical to that form (`parse(print(A)) == A` on the live statement, with the one stated `derivation.query` exception, §16.4).
- The `.cql.json` form is the **canonical AST** of §16.2 — the byte-exact substrate over which a query is diffed, equality-compared, and (where a host seals a stored query) sealed. It is emitted by a tool and read by a tool, never authored. CQL defines no second canonicalization; the AST is serialized under the **same** CLC JSON-C14N rules consumed from the CLC (§3.0, CNL §13.4).

### 26.2 Pragmas, the embedded form, and result media types

- **A `.cql` module carries the `%cql 1.1` version pragma** on line 1 (§4.2); a module that is **time-bearing** (§4.6) carries a second pragma line `%at ts(<utc>)` immediately after it, declaring the evaluation instant `E`. The governing format version is the `%cql` pragma, always line 1 of the `.cql` text, never inferred from the file extension.
- **An embedded single expression** — a CNL Composition `check:` value or a record `derivation.query:` payload — carries **no** pragma. Embedded inside a `.canon` file, it is **opaque inert data** to a CNL processor (CNL §11.5, §15.6): never parsed, compiled, evaluated, or rewritten by CNL at any conformance level. Its CQL version and the **CQL-spec content pin** are carried by the **nearest enclosing** CNL `meta` block's `cql_version` / `cql_pin` fields (CNL §7.2, §15.1): `cql_pin` pins **CQL's** bytes (the CNL→CQL direction), it is **not** the CLC digest. The §3.1 **CLC digest** — which pins the **CNL** bytes the CLC is read from (the CQL→CNL direction) — is a separate, oppositely-directed artifact and is **not** carried in any CNL `meta` field. Its evaluation instant `E` and `self` binding are supplied out-of-band by the CQL host (§4.6, §18.2).
- **Query results emitted `as canon` / `as json` / `as yaml`** (§8.6, §15.1) use the **CNL** media types (CNL §23), because a result is a lossless emission of CNL records in a CNL projection: `application/vnd.canon+text` for `as canon`, `application/vnd.canon+json` for `as json`, and `application/vnd.canon+yaml` for `as yaml` (the pinned canonical-sorted-key YAML projection, a machine projection only, never an authored surface, CNL §14.3, §23).

### 26.3 File conventions

- A `.cql` module **MUST** carry the `%cql 1.1` pragma as its first line; the extension and media type carry **no** semantics beyond naming which form the bytes are. A processor **MUST NOT** depend on the filename for meaning — a module's governing version is its `%cql` pragma, and a stored query's identity is its canonical text (§16.4), not its filename.
- The `.cql.json` AST form and the `.cql` text form are **two projections of one object model**: a tool round-trips between them losslessly (`parse` / `print`, §16.4), they share the CLC's one canonicalization and one normalization (§3.0), and there is exactly one authored surface (`.cql` text) and exactly one substrate identity is computed over (the canonical AST). The `+json` suffix on the media type names which projection the bytes carry; the object model is identical across both.

---

*End of Canon Query Language specification (CQL/1.1).*

