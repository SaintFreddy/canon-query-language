# EXPECTED-CODE: type.value_schema_position
# CLASS: PARSE-FAIL
# START: clause
filter
  f.core.kind equals enum(fact)
end filter
