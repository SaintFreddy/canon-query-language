# EXPECTED-CODE: syntax.noncanonical_literal
# CLASS: PARSE-FAIL
# START: clause
filter
  f.core.confidence equals dec(1e3)
end filter
