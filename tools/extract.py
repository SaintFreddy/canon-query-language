#!/usr/bin/env python3
"""
extract.py — pull fenced code blocks from the CQL/1.1 spec, classify them,
and write the POSITIVE CQL examples to corpus/pos/.

Classification (see §19 / §17 / §20 of the spec):

POSITIVE (must parse under §20):
  A fenced block that is CQL surface text — it contains a CQL statement
  keyword (read/assert/supersede/transition/reject/retract/derive/validate),
  or a `%cql` pragma, or an embedded `check:` condition value (§19.23),
  AND is not one of the excluded artifact kinds below.

EXCLUDED (never written to pos/):
  * ```ebnf grammar blocks (the grammar itself, not example surface).
  * JSON / AST blocks (a `{ "statement": ... }` object, §16/§10.7/§11.4/…).
  * NEGATIVE examples — a block whose FIRST non-blank line is a
    `# <error.code> — …` annotation (the §9.7/§10.8/§11.5/§12.5/§13.9/§14.5
    negative bundles), OR whose body is flagged `# syntax: … does not exist`
    / `# rejected:` (the §7 inline NEGATIVE snippets).  These are MEANT to FAIL.
  * Schematic skeletons containing `…`, `<…>`, or the read-order cheat-sheet
    placeholders (`{ , @base:<id> }`, `# REQUIRED …`) — prose templates, not
    parseable surface.
  * Pure prose / tables / parameter-map JSON lines.

Each positive block is also tagged with a `kind` so validate.py can route it
to the correct %start symbol:
  module    — begins with `%cql` (a full module, possibly multi-statement).
  check     — an embedded `check: <condition-seq>` value (§19.23).
  fragment  — a bare statement or statement-sequence with no pragma
              (the §8–§14 worked snippets and §19.2+ pragma-elided examples).
"""
import os, re, sys, json

SPEC = "/Users/fredericksaintmaximus/Desktop/canon_main/canon-query-language-spec-v1.1.md"
OUTDIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "corpus", "pos")

STMT_KW = ("read", "assert", "supersede", "transition", "reject",
           "retract", "derive", "validate")

# A line that opens a top-level statement (keyword is the first token).
STMT_OPENER = re.compile(r'^\s*(' + "|".join(STMT_KW) + r')\b')

def fenced_blocks(text):
    """Yield (start_line, fence_info, body_lines) for every ``` fenced block."""
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        m = re.match(r'^```(\w*)\s*$', lines[i])
        if not m:
            i += 1
            continue
        info = m.group(1)
        start = i + 1            # 1-based spec line of the opening fence
        body = []
        i += 1
        while i < len(lines) and not re.match(r'^```\s*$', lines[i]):
            body.append(lines[i])
            i += 1
        i += 1                   # skip closing fence
        yield (start, info, body)

def first_nonblank(body):
    for ln in body:
        if ln.strip():
            return ln
    return ""

def classify(info, body):
    """Return (verdict, kind) where verdict in {'pos','neg','skip'}."""
    if info == "ebnf":
        return ("skip", None)
    joined = "\n".join(body)
    stripped = [ln for ln in body if ln.strip()]
    if not stripped:
        return ("skip", None)
    fnb = first_nonblank(body).strip()

    # --- JSON / AST objects (§16, §10.7, …): a block whose first real line
    #     opens a JSON object/array. (CQL surface never starts with { or [.)
    if fnb.startswith("{") or fnb.startswith("["):
        return ("skip", None)
    # Parameter-map example line (§19.21) is prose-embedded, not a fenced CQL block,
    # but guard anyway: a lone `{ "subject": ... }` is JSON.
    if re.match(r'^\{\s*"', fnb):
        return ("skip", None)

    # --- NEGATIVE bundles: first non-blank line is a `# <code> — …` annotation.
    #     The negative §9.7/§10.8/§11.5/§12.5/§13.9/§14.5 blocks all lead with
    #     a `# governance.x …` / `# syntax.x …` / `# duplicate.x …` comment, OR
    #     a `# POSITIVE (contrast)` / `# binding.x` comment. We treat any block
    #     whose lead comment carries an error-code dotted token as NEGATIVE,
    #     EXCEPT the one explicitly marked `# POSITIVE`.
    if fnb.startswith("#"):
        c = fnb.lstrip("#").strip()
        if c.upper().startswith("POSITIVE"):
            # §14.5 positive-contrast block — keep it (strip the comment later).
            pass
        elif re.match(r'^(syntax|governance|duplicate|binding|reference|type|'
                      r'lex|temporal|capability|limit_exceeded|version|'
                      r'produced_id)\b', c):
            return ("neg", None)
        elif "does not exist" in c or "rejected:" in c:
            return ("neg", None)
        # A benign top comment like "# Find Freddy's current city." or
        # "# Lossless export …" is fine — fall through.

    # --- Inline NEGATIVE snippets (§7.1, §7.2, §7.3): lines carrying a
    #     trailing `# rejected:` / `# syntax:` / `# type:` rationale on the
    #     SAME line as a one-liner. These blocks are collections of bad atoms.
    if any(re.search(r'#\s*(rejected:|syntax:|type:|lex:|binding:)', ln)
           for ln in body):
        return ("neg", None)

    # --- Schematic skeletons: ellipsis / angle-bracket placeholders / the
    #     read cheat-sheet. Not parseable surface. BUT a `…` / `<x>` that sits
    #     INSIDE a double-quoted string literal (e.g. `message "…"`) is valid
    #     surface, not a skeleton — so test only the de-stringed text.
    destrung = re.sub(r'"(?:[^"\\]|\\.)*"', '""', joined)
    if "…" in destrung or "..." in destrung:
        return ("skip", None)
    if re.search(r'<[^>]*>', destrung):
        # `<id>`, `<var>`, `<kind-selector>` placeholders → skeleton.
        return ("skip", None)
    if re.search(r'\{\s*,\s*@base', destrung):  # `{ , @base:<id> }` cheat-sheet
        return ("skip", None)

    # --- Embedded check: condition value (§19.23, §7.3 single-line form).
    if fnb.startswith("check:"):
        return ("pos", "check")
    # The §7.3 single-line check: example (line ~580) also starts `check:`.

    # --- Reserved-word LISTING tables (§5.1, Appendix A): a block that is a
    #     bare whitespace-separated list of keywords with NO structural
    #     punctuation (no `:`, no `(`, no `@`, no `.`, no `end`). These are
    #     vocabulary enumerations, not surface, and must be EXCLUDED even
    #     though every token is a keyword. (The §5.1 statement-keyword row is
    #     exactly `read assert supersede … validate`.)
    nonblank = [ln for ln in body if ln.strip()]
    if all(not re.search(r'[:@(){}\[\].]', ln) and "end" not in ln.split()
           for ln in nonblank):
        # No structural token anywhere → a keyword/word listing, not a stmt.
        return ("skip", None)

    # --- Positive CQL surface: a %cql module, or a statement opener.
    is_module = any(ln.strip().startswith("%cql") for ln in body)
    has_stmt = any(STMT_OPENER.match(ln) for ln in body)
    # A %cql module MUST carry ≥1 statement (§20.1: module = version-pragma,
    # [eval-pragma], statement, {statement}); a bare `%cql 1.1` illustration
    # (§4.2) is not a parseable module — skip it.
    if is_module and not has_stmt:
        return ("skip", None)
    if is_module:
        return ("pos", "module")
    if has_stmt:
        return ("pos", "fragment")

    # --- Bare boolean-expression bodies (§7.3 worked filter snippets are full
    #     `filter … end filter`, already caught by has_stmt? No — they have no
    #     statement opener; they are clause-local). A block that is a lone
    #     `filter … end filter` clause, or a lone boolean group, is CQL surface
    #     too — route as a 'clause' fragment.
    if re.match(r'^\s*filter\b', fnb):
        return ("pos", "clause")

    return ("skip", None)

def main():
    with open(SPEC, encoding="utf-8") as f:
        text = f.read()

    if os.path.isdir(OUTDIR):
        for fn in os.listdir(OUTDIR):
            os.remove(os.path.join(OUTDIR, fn))
    else:
        os.makedirs(OUTDIR)

    counts = {"pos": 0, "neg": 0, "skip": 0}
    manifest = []
    seq = 0
    for (start, info, body) in fenced_blocks(text):
        verdict, kind = classify(info, body)
        counts[verdict] += 1
        if verdict != "pos":
            continue
        seq += 1
        # Strip a leading `# POSITIVE (contrast) …` annotation comment line
        # so the file is pure surface; keep benign descriptive comments — the
        # grammar ignores `#` comments anyway.
        out_body = list(body)
        fnb_idx = next((k for k, ln in enumerate(out_body) if ln.strip()), 0)
        if out_body[fnb_idx].strip().lstrip("#").strip().upper().startswith("POSITIVE"):
            out_body = out_body[fnb_idx + 1:]
        content = "\n".join(out_body).rstrip() + "\n"
        fname = f"ex{seq:03d}_L{start:04d}_{kind}.cql"
        with open(os.path.join(OUTDIR, fname), "w", encoding="utf-8") as g:
            g.write(content)
        manifest.append({"file": fname, "spec_line": start, "kind": kind})

    with open(os.path.join(os.path.dirname(OUTDIR), "manifest.json"), "w") as g:
        json.dump(manifest, g, indent=2)

    print(f"fenced blocks: pos={counts['pos']} neg={counts['neg']} "
          f"skip={counts['skip']}")
    print(f"wrote {len(manifest)} positive examples to {OUTDIR}")
    bykind = {}
    for m in manifest:
        bykind[m["kind"]] = bykind.get(m["kind"], 0) + 1
    print("by kind:", bykind)

if __name__ == "__main__":
    main()
