#!/usr/bin/env python3
"""
validate.py — load the CQL/1.1 Lark grammar under LALR(1) and parse every
positive example in corpus/pos/.

Headline objective test (§20.11): the grammar is loaded with parser='lalr'.
Lark's LALR table construction RAISES GrammarAnalyzer errors on any
shift/reduce or reduce/reduce conflict, so a clean load is the machine proof of
the §20.11 zero-conflict claim.  We report the load outcome first.

Then each positive example is parsed under the %start symbol matching its
`kind` (module / fragment / clause / check), and a PASS/FAIL table + summary is
printed.  For each FAIL the Lark error and the offending token are shown.
"""
import os, sys, json, glob
from lark import Lark
from lark.exceptions import (UnexpectedInput, UnexpectedToken,
                             UnexpectedCharacters, GrammarError)

HERE = os.path.dirname(os.path.abspath(__file__))
GRAMMAR = os.path.join(HERE, "grammar", "cql.lark")
POSDIR = os.path.join(HERE, "corpus", "pos")
MANIFEST = os.path.join(HERE, "corpus", "manifest.json")

# kind -> %start symbol
START_FOR_KIND = {
    "module": "module",
    "fragment": "fragment",
    "clause": "clause",
    "check": "check_value",
}
STARTS = ["module", "fragment", "clause", "check_value"]


def load_parsers():
    """Build one LALR parser per start symbol from the SAME grammar text.

    Uses the contextual lexer (Lark's default for lalr) so terminals that share
    a lexical shape (VARIABLE / KEY / SEGMENT / MAPKEY / BLOCKNAME / KINDNAME)
    are disambiguated by the parser state.  A GrammarError / analysis failure
    here IS the §20.11 conflict report.
    """
    with open(GRAMMAR, encoding="utf-8") as f:
        text = f.read()
    parsers = {}
    for st in STARTS:
        parsers[st] = Lark(text, parser="lalr", start=st,
                           lexer="contextual", maybe_placeholders=False)
    return parsers


def describe_error(e):
    if isinstance(e, UnexpectedToken):
        exp = ", ".join(sorted(e.expected)) if e.expected else "?"
        return (f"UnexpectedToken: got {e.token!r} (type {e.token.type}) "
                f"at line {e.line} col {e.column}; expected one of {{{exp}}}")
    if isinstance(e, UnexpectedCharacters):
        return (f"UnexpectedCharacters at line {e.line} col {e.column}: "
                f"{e.char!r}")
    if isinstance(e, UnexpectedInput):
        return f"UnexpectedInput at line {getattr(e,'line','?')}: {e}"
    return f"{type(e).__name__}: {e}"


def main():
    # ---- 1. Load grammar (the LALR conflict test) ----
    print("=" * 72)
    print("STEP 1 — load grammar under LALR(1)  (the §20.11 conflict test)")
    print("=" * 72)
    try:
        parsers = load_parsers()
    except GrammarError as e:
        print("LALR LOAD: *** FAILED ***  (grammar is NOT conflict-free)")
        print(describe_error(e) if isinstance(e, UnexpectedInput) else f"{type(e).__name__}: {e}")
        return 2
    except Exception as e:
        print("LALR LOAD: *** FAILED ***")
        print(f"{type(e).__name__}: {e}")
        return 2
    print("LALR LOAD: OK — grammar loads CONFLICT-FREE under LALR(1) "
          f"for all {len(STARTS)} start symbols.")
    print(f"  start symbols: {', '.join(STARTS)}")

    # ---- 2. Parse the positive corpus ----
    with open(MANIFEST) as f:
        manifest = {m["file"]: m for m in json.load(f)}

    files = sorted(glob.glob(os.path.join(POSDIR, "*.cql")))
    print()
    print("=" * 72)
    print(f"STEP 2 — parse {len(files)} positive examples")
    print("=" * 72)
    print(f"{'FILE':<34} {'KIND':<9} {'SPEC§L':<7} RESULT")
    print("-" * 72)

    npass = nfail = 0
    failures = []
    for path in files:
        fn = os.path.basename(path)
        meta = manifest.get(fn, {})
        kind = meta.get("kind", "fragment")
        specL = meta.get("spec_line", "?")
        start = START_FOR_KIND.get(kind, "fragment")
        with open(path, encoding="utf-8") as g:
            src = g.read()
        try:
            parsers[start].parse(src)
            print(f"{fn:<34} {kind:<9} L{specL:<6} PASS")
            npass += 1
        except UnexpectedInput as e:
            print(f"{fn:<34} {kind:<9} L{specL:<6} FAIL")
            failures.append((fn, specL, start, describe_error(e), e))
            nfail += 1
        except Exception as e:
            print(f"{fn:<34} {kind:<9} L{specL:<6} FAIL")
            failures.append((fn, specL, start, f"{type(e).__name__}: {e}", e))
            nfail += 1

    print("-" * 72)
    print(f"SUMMARY: {npass} PASS / {nfail} FAIL  (of {len(files)})")

    if failures:
        print()
        print("=" * 72)
        print("FAILURES (detail)")
        print("=" * 72)
        for (fn, specL, start, desc, e) in failures:
            print(f"\n### {fn}  (spec §line {specL}, start={start})")
            print(f"  {desc}")
            ctx = getattr(e, "get_context", None)
            if ctx:
                try:
                    with open(os.path.join(POSDIR, fn), encoding="utf-8") as g:
                        print("  context:")
                        for line in e.get_context(g.read()).splitlines():
                            print("    " + line)
                except Exception:
                    pass

    return 0 if nfail == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
