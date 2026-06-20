# EXPECTED-CODE: governance.author_forbidden_field
# CLASS: STATIC
# START: fragment
assert @fact:x
  status: proposed
  kind: sym(fact)
  assertion: "x"
  provenance
    method: sym(derived)
    derivation
      from: [ @fact:a ]
    end derivation
  end provenance
  into @base:freddy-memory
end assert
