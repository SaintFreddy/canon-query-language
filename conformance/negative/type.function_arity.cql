# EXPECTED-CODE: type.function_arity
# CLASS: STATIC
# START: clause
filter
  count(f, f) at_least int(1)
end filter
