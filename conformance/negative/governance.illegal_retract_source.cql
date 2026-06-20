# EXPECTED-CODE: governance.illegal_retract_source
# CLASS: STATIC
# START: fragment
retract @fact:already-rejected
  by @agent:c
  at ts(2026-06-20T00:00:00Z)
  into @base:freddy-memory
end retract
