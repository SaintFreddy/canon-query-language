# EXPECTED-CODE: governance.illegal_transition
# CLASS: STATIC
# START: fragment
transition @fact:x to rejected
  by @agent:c
  at ts(2026-06-20T00:00:00Z)
  into @base:freddy-memory
end transition
