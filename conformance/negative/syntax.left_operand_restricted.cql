# EXPECTED-CODE: syntax.left_operand_restricted
# CLASS: PARSE-FAIL
# START: clause
filter
  int(5) equals f.core.confidence
end filter
