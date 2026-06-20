# EXPECTED-CODE: duplicate.produce_id_collision
# CLASS: STATIC
# START: fragment
derive
  source
    match fact as r
  end source
  produce @fact:dup-{r.core.content.predicate}
    status: submitted
    kind: sym(fact)
    assertion: "x"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
