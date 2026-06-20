# EXPECTED-CODE: type.comparator_arity
# CLASS: PARSE-FAIL
# START: clause
filter
  f.core.confidence is_none dec(0.7)
end filter
