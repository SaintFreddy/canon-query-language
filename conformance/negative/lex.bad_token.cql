# EXPECTED-CODE: lex.bad_token
# CLASS: PARSE-FAIL
# START: clause
filter
  f.core.confidence at_least dec(0.7) §
end filter
