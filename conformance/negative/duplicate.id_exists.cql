# EXPECTED-CODE: duplicate.id_exists
# CLASS: STATIC
# START: fragment
assert @fact:dubai-residence
  status: proposed
  kind: sym(fact)
  assertion: "x"
  into @base:freddy-memory
end assert
