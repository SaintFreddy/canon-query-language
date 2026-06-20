# EXPECTED-CODE: governance.self_supersession
# CLASS: STATIC
# START: fragment
supersede @fact:a with @fact:a
  by @agent:c
  at ts(2026-06-20T00:00:00Z)
  into @base:freddy-memory
end supersede
