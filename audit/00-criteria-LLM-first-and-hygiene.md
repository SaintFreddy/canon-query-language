# Canon DSLs — LLM-First & Language-Hygiene Criteria (v1)

> The gold-standard rubric every line of syntax in CNL and CQL must pass. Section A is what makes a construct reliably expressible by an in-context-only LLM of *any* family; Section B is sound-language / spec-quality hygiene re-read through the probabilistic-parser lens. Human readability is deliberately **not** a criterion — it appears only in H10 as a mis-grounding to detect and remove.

**Count:** 14 LLM-first (L) + 10 hygiene (H) = 24 criteria.

---

## Section A — LLM-First Expression Criteria

### L1 — One canonical way / single encoding

**Rule:** Every semantic operation, value, and construct has exactly one surface form, and the language ships exactly one encoding — no synonyms, sugar, shorthand, alias, or parallel v2/compact dialect.

**Why:** Every redundant form is a decision fork where an in-context-only model can pick or blend a path and mis-complete it, halves effective example density in a short spec, and destroys self-checking (any of N shapes 'looks fine'); a parallel compact encoding directly cancels the verbosity-for-soundness thesis. Verbosity-over-tokens is the correct trade; density, if ever needed, comes from a non-authored external codec, never a second surface the model writes.

**How to check a line:** For the line, identify the semantic intent it expresses, then search the grammar/spec for any other production, keyword, or spelling that expresses the same intent; if a second form exists, fail. Confirm the line contains no token marked or describable as 'alias', 'shorthand', 'sugar', 'alternatively', 'compact', or 'v2'. As an aggregate proxy at this grammar position, count the distinct legal next surface forms a model could emit; a high local branching factor relative to the language's stated ceiling is a fail (vocabulary-complexity bound, cf. Magpie ~0.107 vs Rust ~0.225).

*Sources: Brief1 P1/§4/§9.11-12; Brief2 RULE M+F/§2.5; Brief3 §4/§11/§12/meta-2; Brief4 §6*

---

### L2 — Named structured operations, no positional args, no precedence

**Rule:** Every operation is a named call whose operands are named keys (name=value), with no reliance on argument position and no infix operators carrying precedence or associativity.

**Why:** Positional conventions and operator precedence are non-local, prior-driven inferences a model reconstructs from memory and silently gets wrong (transposition and mis-grouping pass every syntax check); named keys turn a memory problem into a local labeling problem and free the only degree of freedom (order) that carries no meaning.

**How to check a line:** Check that the line's meaning does not depend on the order of its operands and that every operand slot carries a fixed spelled-out key; permuting the name=value pairs must yield an identical AST. Confirm there is no binary-infix operator whose grouping depends on a precedence/associativity table. Any bare positional operand, or any expression requiring a precedence table to parse, fails.

*Sources: Brief1 P2; Brief2 RULE A+P*

---

### L3 — One glyph one meaning; context-free lexing

**Rule:** No symbol or glyph is overloaded across contexts, and every token's lexical category is determinable in isolation without parser state or lookahead; comparison/assignment/binding use lexically distinct word-like tokens.

**Why:** A glyph with multiple meanings forces context-reconstructed disambiguation that fails, and a token stream that is itself ambiguous cannot be recovered even by a downstream parser; word-like distinct tokens also resist the model's strong cross-language priors (= meaning both assign and equals).

**How to check a line:** Build the lexeme-to-meaning map for every symbol on the line; if any lexeme maps to two meanings (e.g. = as assign vs compare, < as less-than vs delimiter vs generic), fail. Verify each token's category can be assigned by the lexer alone; if disambiguation needs parser context or right-context lookahead, fail.

*Sources: Brief2 RULE O; Brief3 §1 overlay*

---

### L4 — Whitespace semantically inert

**Rule:** Structure never depends on whitespace, indentation, line breaks, or spacing; all of these are pure formatting the parser ignores outside quoted strings.

**Why:** Leading-whitespace tokens are variable-width and merge erratically in BPE/SentencePiece tokenizers, so a model cannot reliably 'see' indentation depth; indentation-significant structure yields valid documents with wrong structure — the worst failure mode because nothing errors.

**How to check a line:** Take the line/section, collapse every run of whitespace (outside string literals) to a single space and re-parse; if the resulting AST differs, structure leaked into whitespace and it fails. Confirm no rule on the line references columns, indentation depth, or alignment.

*Sources: Brief2 RULE W; Brief4 §2*

---

### L5 — Self-typing literals, no shape inference

**Rule:** Every scalar literal carries a mandatory, prefix-visible type tag/constructor that fixes its type at its own site, with exactly one textual form per value and no type ever inferred from the literal's spelling or from distant context.

**Why:** Type-from-spelling is the root cause of the entire YAML/JSON ambiguity class (Norway problem, snowflake-id corruption); an in-context model cannot memorize a version-divergent coercion table, so type must be declared inline, never divined, and stricter than Magpie's residual 'constant-type-follows-return-type' non-locality.

**How to check a line:** For each literal on the line, confirm its type is set by an explicit tag/constructor present at the literal, not by a content regex (digit count, leading zero, colon, dashes) nor by a remembered return type or schema. Verify a value that 'looks like' a bool/number/date/ref (e.g. NO, 1.0, 08, 22:22, 0x1F, 2026-06-19, a 20-digit id) can only be a string and can never be reinterpreted; verify there is exactly one canonical spelling (e.g. no 1_000 vs 1000 vs 1e3). If any literal is bare/untagged or admits multiple spellings, fail.

*Sources: Brief1 P5/§7.3; Brief2 RULE L; Brief4 Lesson L/§1*

---

### L6 — No implicit coercion

**Rule:** No value changes type implicitly anywhere; every type change is an explicit, named conversion operation and conditions accept only an explicitly-produced boolean (no truthiness).

**Why:** Coercion is a hidden rule set a model applies by analogy to training languages inconsistently, producing syntactically-fine semantically-wrong programs that no validity check catches — the worst category.

**How to check a line:** Check that every operation on the line whose operands' declared types differ from its signature is rejected rather than silently coerced; confirm any int->float, string<->number, or to-bool transition is written as a named convert op. If the line relies on widening, truthiness, or any silent conversion, fail.

*Sources: Brief1 P5; Brief2 RULE C; Brief4 §1*

---

### L7 — No toolchain-inferred 'magic'

**Rule:** No construct requires the toolchain to infer something not written in the source — capture sets, lifetimes, type defaulting, overload/dispatch resolution, implicit conversions, auto-derived behavior — each such inference is either forbidden or reified as an explicit, named, written artifact.

**Why:** Whatever the compiler must infer, a model that never trained on the language must also infer to write it — and it has no reliable basis, so it hallucinates; 'compiler infers it' equals 'model must hallucinate it'.

**How to check a line:** For the construct on the line, ask what a compiler would have to infer to give it meaning; enumerate any inferred quantity. If any such quantity exists and is not written explicitly in the source (e.g. closures with implicit capture, default arguments, overloading, ambient effects/context), fail. Confirm Magpie-style reification (e.g. explicit TCallable with written capture set) where the feature is kept.

*Sources: Brief1 P6/§7.5; Brief2 (priors); Brief3 §5 overlay*

---

### L8 — Nothing optional or elidable

**Rule:** Every syntactic element is either always-required or never-permitted; there are no optional tokens, defaults, elisions, or 'may be omitted' constructs, and omission never carries inferred meaning.

**Why:** Each optional element is a decision point where different model families guess differently, fragmenting the corpus and the in-context generalization; optionality is the combinatorial enemy of example-driven learning and yields multiple serializations of one program.

**How to check a line:** Scan the line/section for any element that may be present or absent, any default value applied when something is unwritten, and any spec phrase 'optional', 'may omit', 'defaults to', 'if not specified'. Confirm the corresponding grammar has zero '?' quantifiers on terminals and no X -> Y | epsilon ornament rules. Any optionality fails.

*Sources: Brief2 RULE E; Brief4 §5*

---

### L9 — Local checkability (bounded window + flat symbol table)

**Rule:** Every well-formedness, scope, safety, and ownership rule is decidable by inspecting a bounded local region (one statement or block) plus a flat table of declared names, with sigil-disambiguated identifier namespaces, single-assignment/no-shadowing, and no dependence on hidden ambient state or whole-program flow.

**Why:** A transformer maintains cross-span state only via soft attention that decays with distance; Rust's borrow checker is hard precisely because its rule is non-local, whereas block-local syntactically-checkable invariants and SSA remove the question 'which binding is live / what state holds here?' that requires whole-program simulation.

**How to check a line:** For each rule the line is subject to, attempt to decide it using only that line/block and a flat list of declared names (no nesting stack, no counts, no global flow simulation); if deciding it requires whole-program reasoning or remembered non-local state, fail. Confirm each identifier class carries a mandatory distinct sigil, no name is rebound/shadowed, and every use resolves locally to exactly one definition. Confirm a reference is lexically distinct from a string equal to its target.

*Sources: Brief1 P3/P7; Brief2 RULE S; Brief3 §6; Brief4 §3*

---

### L10 — Named, identifier-echoing closers

**Rule:** Every block is closed by a unique named closer that names (and ideally repeats the identifier of) what it closes, so nesting is reconstructable without counting and truncation fails locally.

**Why:** Balanced nesting is a context-free counting constraint a transformer has no counter for and loses over long spans; echoing the opener's name converts a counting problem (hard for attention) into a copy problem (easy via induction heads) and makes a dropped/truncated token a hard, located error rather than a silently-valid shorter document.

**How to check a line:** For each opener on the line, confirm a matching named closer exists, that the closer lexeme is unique to that construct type (no two construct types share a closer), and that the closer echoes the opener's identifier where applicable. Verify the tree is reconstructable with all whitespace removed and without counting pending opens; a bare/symbolic or depth-ambiguous closer fails.

*Sources: Brief2 RULE D/§1.13; Brief4 §2*

---

### L11 — Closed, tokenizer-portable keyword set

**Rule:** The structural vocabulary is a closed, finite, enumerated set of common whole-word space-delimited keywords that tokenize stably and identically across major model families, with no keyword that is a near-miss (edit-distance ~1) to a foreign language's keyword of different meaning.

**Why:** Models emit tokens not characters; non-portable or near-miss lexemes raise per-token uncertainty and invite the model to substitute the trained variant (elif, SELECT, fn) the DSL never defined, and a closed enumerated set lets a cheap validator and the model itself reject out-of-vocabulary tokens.

**How to check a line:** Confirm every keyword on the line is in the spec's enumerated closed list. Run the keyword through the tokenizers of the major families (GPT/Claude/Llama/Gemini); fail if it splits into >2 subwords, tokenizes differently across families, or relies on a rare glyph or multi-char symbol cluster (==, :=, |>, non-ASCII). Fail if it is edit-distance-1 from a common foreign keyword with a different meaning (fn/func, elif/elsif) — a hallucination magnet.

*Sources: Brief2 RULE T+K/§1.11-12; Brief1 §7.1; Brief3 §8 overlay*

---

### L12 — Order-independent statement meaning

**Rule:** The meaning of a document does not depend on the order in which its statements/clauses appear (orderings that carry no meaning are explicitly free; any ordering that does carry meaning is fixed, stated, and minimized).

**Why:** An LLM emits statements in a non-deterministic order; CUE's order-independent unification shows that order-insensitive semantics make it impossible for emission order to corrupt meaning, while undocumented order-sensitivity is a silent divergence point across families.

**How to check a line:** Take the section, permute the order of its independent statements/clauses, and confirm the semantics (and ideally the canonical form) are unchanged; if reordering changes meaning without the spec explicitly fixing and justifying that order, fail. Confirm any meaning-bearing order is stated explicitly, not left for the model to discover.

*Sources: Brief4 §5 (CUE)/§7; Brief1 P2 (free meaningless order)*

---

### L13 — Fixed mandatory document skeleton

**Rule:** The top-level document has a fixed, ordered, machine-enforced section template that every artifact must follow exactly, with deviation a parse error.

**Why:** A rigid skeleton is a fixed prompt-completion scaffold: the model emits the same frame every time and confines variance to the body, shrinking 'where does this go?' decisions to zero.

**How to check a line:** Check the section against the mandated top-level template (e.g. module, exports, imports, body in that exact order); any reordering, omission, or extra top-level section that is not rejected by the grammar fails. Confirm the order is enforced by the parser, not merely conventional.

*Sources: Brief1 P8*

---

### L14 — No false-friend syntax (anti-priors)

**Rule:** No construct visually resembles a well-known format or trained language while differing from it in meaning, and no construct lets a model that never saw this language be accidentally right by habit.

**Why:** In-context-only models fight strong priors from trained languages; a construct that imports the wrong rule by surface resemblance is maximally surprising, and any place where habit (not the written program) supplies the answer is where unconstrained generation diverges.

**How to check a line:** For the line, ask: does it look like JSON/YAML/XML/S-expr/SQL/Python/Rust etc. but behave differently (trailing-comma rules, duplicate-key semantics, comment syntax, quoting, equality)? If yes, fail (high severity). Then ask the Magpie test: could a model relying purely on a trained-language habit produce this line correctly without consulting the spec? If a habit (precedence, widening, capture, fall-through, idiom) would supply the answer, the construct leaks a prior and fails — either remove the habit's foothold or make the surface visibly distinct.

*Sources: Brief1 §8; Brief3 §7 overlay (false-friend); Brief2 §1.12*

---

## Section B — Language-Hygiene / Spec-Quality Criteria

### H1 — Unambiguous machine-checkable grammar

**Rule:** The surface syntax is defined by a single explicit context-free grammar with exactly one derivation per valid input, conflict-free under a stated bounded-lookahead parsing class (LL(1)/LALR(1)), with every construct's category decidable from a short fixed prefix.

**Why:** Formal unambiguity is necessary; for the probabilistic next-token parser it must also be single-token-decidable so the model never commits to a structure before knowing what it is. A grammar that needs prose to disambiguate is ambiguous for both an LR parser and a model.

**How to check a line:** Confirm every construct named in prose on this section has a corresponding formal production, defined terminals (explicit regex/char classes), and that the production introduces no 'disambiguate-by-context' prose note. Mechanically check that the alternatives at this rule have disjoint FIRST sets (or the LR construction is conflict-free) — loading the grammar into a parser generator must yield zero ambiguity/shift-reduce/reduce-reduce warnings. Confirm the construct is classifiable from its first token (no commit-before-you-know). Any prose-only or ambiguous production fails.

*Sources: Brief3 §1/§2*

---

### H2 — Total, deterministic semantics; no overloaded sentinel

**Rule:** Every well-formed construct has exactly one defined meaning with no undefined/implementation-defined/unspecified behavior; each distinct semantic state (including absence/empty/unknown) has its own explicit token rather than an overloaded null; and every invalid input maps to a defined rejection, never to silent acceptance or a dangling/null fallthrough.

**Why:** Underspecified semantics are catastrophic because different model families fill the gap differently and confidently; a single undifferentiated null (SQL's three-valued NULL) and 'absence-means-context-dependent-thing' are semantic black holes that producers and consumers silently disagree about.

**How to check a line:** Cross-reference the grammar construct on this line against the semantics section; a construct with no semantics clause is a totality gap (fail). Scan for 'undefined', 'implementation-defined', 'unspecified', 'may', 'arbitrary order', 'left to the implementation' — each is a fail unless an explicitly-bounded documented exception. Ask: would two competent models from different families, reading only this spec, necessarily produce the same meaning? If not, fail. Confirm no single token (e.g. null) carries multiple meanings, that field omission is either illegal or has exactly one defined meaning, and that a dangling reference is a hard error, not a silent null.

*Sources: Brief3 §5; Brief4 §4 (null) / §3 (dangling refs)*

---

### H3 — Bounded, terminating, resource-limited

**Rule:** Evaluation and parsing are guaranteed to terminate and are decidable, with no Turing-completeness or general recursion, no self-amplifying construct, and stated bounds on nesting depth, document size, repetition, and reference fan-out.

**Why:** Bounded expressiveness (Dhall totality, Datalog decidability) guarantees one terminating meaning and immunity-by-construction to amplification attacks; power should come from constrained expressiveness, not added syntax.

**How to check a line:** Check the construct for any unbounded recursion, macro/template/reference expansion, or general-recursion query feature; if a small input could force unbounded work and the spec does not forbid it, fail (billion-laughs/DoS class). Confirm the spec states or mandates depth/size/expansion limits, that there is no anchor/alias inline-expansion mechanism, and that query evaluation is decidable and terminating (Datalog/Dhall-style bounded expressiveness).

*Sources: Brief3 §15 (resource limits); Brief4 §5 (totality/termination) / §3 (billion-laughs)*

---

### H4 — Lossless canonicalization & pinned encoding

**Rule:** There is exactly one canonical byte-serialization per program, parse-then-print is the identity (modulo inert whitespace), and character encoding, Unicode normalization, line endings, and number formats are pinned so equal content has identical bytes.

**Why:** A single canonical form lets model output be validated deterministically and lets different families converge on byte-identical output for one intent; unpinned encoding/normalization silently breaks hashing and equality. (Every formatting rule must trace to soundness/LLM-legibility, not VCS/human ergonomics — see H10.)

**How to check a line:** Take the example/line, parse and re-serialize it; the result must equal the canonical form byte-for-byte (print is injective on ASTs and a fixpoint). Confirm the spec pins UTF-8, a Unicode normalization form (e.g. NFC), line endings, and number lexical forms. Confirm equality/identity/dedup/signing is defined over the canonical form, not raw bytes. Any construct admitting two byte-spellings of one meaning with no canonicalization rule fails.

*Sources: Brief3 §12; Brief2 RULE F; Brief1 P9 (CSNF); Brief4 §6*

---

### H5 — Enumerated, machine-actionable error model

**Rule:** Errors are first-class: a closed enumerated catalog with stable codes, every rejection path maps to a named error with defined trigger and reporting precedence, each error carries a structured machine-actionable payload, and no malformed input is silently accepted.

**Why:** The error model is the agent's repair feedback loop; stable enumerated codes mapping to a bounded fix class let an agent map error->fix deterministically, and silent acceptance hides bugs and diverges across model families.

**How to check a line:** For every 'is invalid' / 'MUST NOT' / 'is rejected' implied by this section, confirm a corresponding named catalog entry with a stable code, a defined trigger, and (where multiple errors could apply) a defined precedence. Confirm the error carries structured fields (location, offending token, expected set) usable for self-correction. Any unmapped rejection, free-text-only diagnostic, or 'silently ignore/drop' behavior fails.

*Sources: Brief3 §13; Brief1 P10*

---

### H6 — Completeness, consistency, regularity & evolution

**Rule:** The spec is self-contained for its version with no load-bearing TBD/forward-promise (including any v2/compact encoding), every internal cross-reference and grammar non-terminal resolves, each fact has a single authoritative source with no contradictions across sections, rules apply uniformly with no unjustified special cases, and the versioning/compatibility policy is explicit.

**Why:** Forward-promises and a parallel v2 are completeness-and-regularity liabilities that self-cancel the one-canonical-way value proposition; because models learn fresh each session from the attached spec, the governing version must be inferable from the artifact and unknown constructs caught rather than silently mishandled.

**How to check a line:** Grep this section for 'TBD','TODO','future version','v2 will','reserved for future use','coming soon'; for each, fail if any currently-normative construct depends on the deferred thing. Confirm every 'see section X' resolves to populated content, every RHS non-terminal is defined and reachable, and the grammar/semantics/prose do not disagree (e.g. optional in one, required in another). Scan for 'except','unless','special case','by convention' — each is a candidate irregularity that fails unless it can be generalized away. Confirm whether each symbol category is closed or open is stated, and confirm an explicit version identifier (in-context-visible), unknown-version handling, breaking-change classification, and a reject-unknown default are specified.

*Sources: Brief3 §11/§17/§4/§14/§8/meta-1; Brief4 §6*

---

### H7 — Examples provably conform

**Rule:** Every example in the spec parses under the stated grammar, evaluates to exactly the meaning the semantics section assigns, introduces no syntax not formally defined, and the spec includes negative (rejected) examples confirmed to be rejected by the rules as written.

**Why:** In-context learners imitate examples over prose when they conflict, so a single non-conforming example actively teaches the wrong thing and is higher-severity than a prose ambiguity; dense, correct, both-polarity examples are the model's primary signal.

**How to check a line:** Take each example in this section, parse it against the grammar (fail if rejected), and compute its meaning from the semantics clauses (fail if it differs from the stated result). Cross-check every token against the lexical/grammar definitions (fail if it uses undefined syntax). Confirm error-illustrating examples trigger the named catalog error, and that major rules have negative examples that the rules reject.

*Sources: Brief3 §16*

---

### H8 — Untrusted-input & injection safety

**Rule:** Processing untrusted input is safe: the escaping/quoting scheme is complete so no data value can escape its delimiter into structure, parsing performs no ambient I/O or code execution, and content in data positions can never be construed by the consuming agent as instructions/directives.

**Why:** Data-to-structure escape is classic injection; the LLM-specific analogue is prompt-injection at the language level — since the document is processed by a model that also reads instructions, the data/instruction boundary must be hard and syntactically enforceable.

**How to check a line:** For each quoting/escaping rule on the line, test whether any value containing the delimiter, escape char, newline, null byte, or version marker can break out of its data position; an escaping gap fails (high severity). Confirm no construct triggers I/O, network, file access, or expansion as a side effect of parsing. Confirm there is a stated, syntactically-enforced boundary (delimited, escaped, length-bounded) such that data-position content is never treated as agent directives. A space that mixes instructions and data undelimited is top-severity fail.

*Sources: Brief3 §15; Brief4 §3*

---

### H9 — RFC-2119 normative rigor & validatability

**Rule:** Normative keywords (MUST/MUST NOT/SHOULD/MAY) are used precisely and capitalized, every MUST/MUST NOT has a corresponding detection-and-rejection path, every SHOULD states its non-compliance consequence, and every normative rule is mechanically checkable such that a deterministic reference validator can be built from the spec alone.

**Why:** Unenforceable or casually-stated requirements leave normative gaps that different model families resolve differently; the existence of a deterministic reference validator definable from the spec is the ultimate test that grammar, static rules, and semantics agree and that soundness can be cheaply enforced.

**How to check a line:** Confirm the spec cites RFC 2119/BCP 14 and that normative force on this line lives only in capitalized keywords (flag lowercase 'must' used normatively, and any normative claim buried in an example/note). For each MUST/MUST NOT, identify the input that would violate it and confirm the spec defines that the violation is detected and rejected; an unenforceable MUST fails. For each SHOULD, confirm a stated consequence and deviation condition. Confirm the rule maps to a concrete validator check; a property the spec asserts but cannot be mechanically validated fails.

*Sources: Brief3 §10/meta-5*

---

### H10 — Justification re-grounding audit

**Rule:** No surviving design decision rests on human-readability, git/diff-friendliness, typing ergonomics, or token-saving that increases ambiguity; every choice is grounded in soundness, decoding-determinism, or in-context LLM-legibility, and verbosity is justified by ambiguity-removal/retry-elimination rather than by appearance.

**Why:** Per the controlling constraint, human-ergonomic justifications are mis-grounded for an LLM-first language; most such decisions have a stronger LLM-legibility justification available, and the verbosity-over-tokens trade is correct precisely because it buys soundness, not because it reads well.

**How to check a line:** Grep the rationale text for this decision for 'human-readable','readable','git-friendly','diff-friendly','ergonomic','concise to type','looks nice','saves tokens'. For each hit, fail unless the decision is re-derived purely from soundness/LLM-legibility (or the human-ergonomic choice is dropped/reversed where it hurts soundness or single-way-ness). Confirm any verbosity is justified by reduced ambiguity/retries, and any token-saving justification that raises ambiguity is failed. Human-readability must never appear as a positive design criterion.

*Sources: Brief1 §5; Brief2 §2.4; Brief3 meta-4; Brief4 §6*

---

## Synthesis note

Synthesized the four briefs into a 24-criterion gold-standard rubric (14 LLM-first + 10 hygiene), each atomic, non-redundant, and per-line testable, against which every syntax line of the two DSL specs is to be judged.

Section A (LLM-first, L1-L14) captures what makes a construct reliably expressible by an in-context-only model of any family: one canonical way / single encoding with a vocabulary-complexity ceiling (L1); named structured operations with named order-free args and no precedence (L2); one-glyph-one-meaning context-free lexing (L3); inert whitespace (L4); self-typing literals with no shape inference (L5); no implicit coercion (L6); no toolchain-inferred magic (L7); nothing optional (L8); strictly local checkability with sigil namespaces and single-assignment (L9); named identifier-echoing closers so nesting needs no counting (L10); a closed, tokenizer-portable, near-miss-free keyword set (L11); order-independent statement meaning (L12); a fixed document skeleton (L13); and the anti-priors residual that bans false-friend syntax and any 'accidentally-right-by-habit' construct (L14).

Section B (hygiene, H1-H10) captures sound-language and spec-quality requirements re-read through the probabilistic-parser lens: unambiguous single-token-decidable grammar (H1); total/deterministic semantics with no overloaded null and no silent acceptance (H2); bounded/terminating/resource-limited evaluation (H3); lossless canonicalization with pinned byte encoding (H4); an enumerated machine-actionable error model (H5); completeness/consistency/regularity plus versioning, with no load-bearing TBD or v2 forward-promise (H6); provably-conforming examples (H7); untrusted-input and data-vs-agent-instruction injection safety (H8); RFC-2119 rigor plus reference-validator validatability (H9); and a justification re-grounding audit (H10).

The user's constraints are folded in: verbosity-over-tokens is affirmed as correct (L1 rationale, H10); one-canonical-way is the prime directive (L1) reinforced by H4/H6; no-reliance-on-training-priors is enforced by L14 plus L2/L3/L5/L6; and human-readability appears nowhere as a positive criterion — it is present only in H10 as a mis-grounding to detect, re-ground, or remove. All four briefs converged on dropping the v2/compact dual encoding; that resolution is enforced jointly by L1 (single encoding), H6 (no forward-promise), and H4 (single canonical form), with density delegated to a non-authored external codec. No files needed to be read; this was pure synthesis of the supplied briefs.
