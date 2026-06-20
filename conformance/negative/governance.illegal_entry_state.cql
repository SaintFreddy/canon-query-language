# EXPECTED-CODE: governance.illegal_entry_state
# CLASS: STATIC
# START: fragment
assert @fact:x
  status: superseded
  kind: sym(fact)
  assertion: "x"
  into @base:freddy-memory
end assert
