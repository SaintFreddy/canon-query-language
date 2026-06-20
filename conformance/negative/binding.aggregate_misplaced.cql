# EXPECTED-CODE: binding.aggregate_misplaced
# CLASS: STATIC
# START: clause
filter
  count(f) at_least int(1)
end filter
