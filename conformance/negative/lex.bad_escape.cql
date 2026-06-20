# EXPECTED-CODE: lex.bad_escape
# CLASS: PARSE-FAIL
# START: clause
filter
  n.core.content.topic equals "a\qb"
end filter
