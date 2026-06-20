#!/usr/bin/env python3
"""
run.py — the Canon Query Language (CQL/1.1) conformance harness.

Loads the proven §20 grammar (../grammar/cql.lark) under LALR(1) — which, by
loading conflict-free, *proves* the grammar is unambiguous — and runs the
formalized conformance corpus:

  (a) POSITIVES — every snippet in ./positive MUST parse.
  (b) PARSE-FAIL negatives — every negative tagged `CLASS: PARSE-FAIL` MUST FAIL
      to parse (the §20 grammar rejects the lex/syntax-shape violation).
  (c) STATIC negatives — every negative tagged `CLASS: STATIC` MUST PARSE (the
      §17 static rule it violates is out of grammar scope); its expected error
      code is recorded, to be checked by a full reference validator.

A PARSE-FAIL that parses, or a STATIC that fails to parse, is a MISMATCH
(non-zero exit). CQL consumes the Common Lexical Core from CNL/1.1; the grammar
transcribes those terminals so this harness is self-contained.

Usage:  python3 run.py
"""
import os, re, sys, json, glob
from lark import Lark

HERE = os.path.dirname(os.path.abspath(__file__))
GRAMMAR = os.path.join(HERE, "..", "grammar", "cql.lark")

STARTS = ["module", "fragment", "clause", "check_value"]
KIND_TO_START = {"module": "module", "fragment": "fragment",
                 "clause": "clause", "check": "check_value"}


def load_parsers():
    text = open(GRAMMAR, encoding="utf-8").read()
    # LALR + contextual lexer: a clean load is the unambiguity proof.
    return {s: Lark(text, start=s, parser="lalr",
                    lexer="contextual", maybe_placeholders=False) for s in STARTS}


def header(text):
    code = klass = start = None
    for line in text.splitlines():
        if (m := re.match(r"#\s*EXPECTED-CODE:\s*(\S+)", line)):
            code = m.group(1)
        if (m := re.match(r"#\s*CLASS:\s*(\S+)", line)):
            klass = m.group(1)
        if (m := re.match(r"#\s*START:\s*(\S+)", line)):
            start = m.group(1)
        if not line.startswith("#") and line.strip():
            break
    return code, klass, start


def positive_start(path):
    # filename encodes the kind: exNNN_LNNNN_<kind>.cql
    m = re.search(r"_([a-z]+)\.cql$", os.path.basename(path))
    return KIND_TO_START.get(m.group(1) if m else "fragment", "fragment")


def parses(parser, text):
    try:
        parser.parse(text)
        return True
    except Exception:
        return False


def main():
    print("=" * 70)
    print("CQL/1.1 CONFORMANCE HARNESS")
    print("=" * 70)
    parsers = load_parsers()
    print(f"\nGrammar: {len(parsers)}/{len(STARTS)} start symbols loaded "
          f"LALR(1) conflict-free  (a clean load proves §20 is unambiguous)\n")

    pos = sorted(glob.glob(os.path.join(HERE, "positive", "*.cql")))
    pos_pass = 0
    for p in pos:
        ok = parses(parsers[positive_start(p)], open(p, encoding="utf-8").read())
        pos_pass += ok
        if not ok:
            print(f"  POSITIVE FAIL  {os.path.basename(p)}")

    neg = sorted(glob.glob(os.path.join(HERE, "negative", "*.cql")))
    pf = st = pf_ok = st_ok = 0
    codes = set()
    for p in neg:
        t = open(p, encoding="utf-8").read()
        code, klass, start = header(t)
        codes.add(code)
        body = "\n".join(l for l in t.splitlines() if not l.startswith("#"))
        parsed = parses(parsers.get(start, parsers["module"]), body)
        if klass == "PARSE-FAIL":
            pf += 1; ok = not parsed; pf_ok += ok
        else:
            st += 1; ok = parsed; st_ok += ok
        if not ok:
            print(f"  NEGATIVE MISMATCH  {os.path.basename(p)}  [{klass}] expected {code}")

    print(f"POSITIVES                : {pos_pass}/{len(pos)} parse")
    print(f"PARSE-FAIL negatives     : {pf_ok}/{pf} reject")
    print(f"STATIC negatives         : {st_ok}/{st} parse (code recorded)")
    print(f"Error codes covered      : {len([c for c in codes if c])} (one negative per §17.2 code)")

    json.dump({"positives": {"total": len(pos), "pass": pos_pass},
               "negatives": {"parse_fail": pf, "parse_fail_reject": pf_ok,
                             "static": st, "static_parse": st_ok,
                             "codes": sorted(c for c in codes if c)}},
              open(os.path.join(HERE, "coverage.json"), "w"), indent=2)

    all_ok = (pos_pass == len(pos)) and (pf_ok == pf) and (st_ok == st)
    print("-" * 70)
    print("OVERALL:", "ALL CHECKS PASS" if all_ok else "FAILURES PRESENT")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
