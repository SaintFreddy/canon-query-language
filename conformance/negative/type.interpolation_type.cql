# EXPECTED-CODE: type.interpolation_type
# CLASS: STATIC
# START: fragment
derive
  source
    match fact as r
  end source
  produce @fact:x-{r.core.content.qualifiers}
    status: submitted
    kind: sym(fact)
    assertion: "x"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
