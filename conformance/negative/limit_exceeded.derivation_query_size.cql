# EXPECTED-CODE: limit_exceeded.derivation_query_size
# CLASS: STATIC
# START: fragment
derive
  source
    match fact as r
  end source
  produce @fact:x-{r.core.content.subject_ref}
    status: submitted
    kind: sym(fact)
    assertion: "x"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
