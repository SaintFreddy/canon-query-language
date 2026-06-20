# EXPECTED-CODE: reference.target_base_mismatch
# CLASS: STATIC
# START: fragment
transition @fact:not-here to canonical
  by @agent:c
  at ts(2026-06-20T00:00:00Z)
  into @base:freddy-memory
end transition
