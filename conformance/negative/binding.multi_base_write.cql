# EXPECTED-CODE: binding.multi_base_write
# CLASS: STATIC
# START: fragment
assert @fact:a
  status: proposed
  kind: sym(fact)
  assertion: "x"
  into @base:one
end assert
assert @fact:b
  status: proposed
  kind: sym(fact)
  assertion: "y"
  into @base:two
end assert
