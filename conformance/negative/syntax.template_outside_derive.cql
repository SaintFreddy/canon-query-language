# EXPECTED-CODE: syntax.template_outside_derive
# CLASS: STATIC
# START: fragment
assert @fact:x
  status: proposed
  kind: sym(fact)
  assertion: "see {f.core.x}"
  into @base:freddy-memory
end assert
