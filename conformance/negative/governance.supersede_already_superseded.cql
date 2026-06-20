# EXPECTED-CODE: governance.supersede_already_superseded
# CLASS: STATIC
# START: fragment
supersede @fact:old-superseded with @fact:s
  by @agent:c
  at ts(2026-06-20T00:00:00Z)
  into @base:freddy-memory
end supersede
