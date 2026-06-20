# EXPECTED-CODE: produced_id.invalid
# CLASS: STATIC
# START: fragment
derive
  source
    match fact as r
  end source
  produce @fact:sib-{r.core.content.subject_ref}
    status: submitted
    kind: sym(fact)
    assertion: "x"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
