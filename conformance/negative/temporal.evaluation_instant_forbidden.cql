# EXPECTED-CODE: temporal.evaluation_instant_forbidden
# CLASS: STATIC
# START: module
%cql 1.1
%at ts(2026-06-20T00:00:00Z)
assert @fact:x
  status: proposed
  kind: sym(fact)
  assertion: "x"
  into @base:freddy-memory
end assert
