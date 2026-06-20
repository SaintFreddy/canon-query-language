# EXPECTED-CODE: syntax.produce_id_no_slot
# CLASS: STATIC
# START: fragment
derive
  source
    match fact as r
  end source
  produce @fact:static-id
    status: submitted
    kind: sym(fact)
    assertion: "x"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
