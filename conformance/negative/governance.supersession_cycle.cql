# EXPECTED-CODE: governance.supersession_cycle
# CLASS: STATIC
# START: fragment
supersede @fact:a with @fact:b
  by @agent:c
  at ts(2026-06-20T00:00:00Z)
  into @base:freddy-memory
end supersede
