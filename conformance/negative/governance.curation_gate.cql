# EXPECTED-CODE: governance.curation_gate
# CLASS: STATIC
# START: fragment
derive
  source
    match fact as r
  end source
  produce @fact:x-{r.core.content.subject_ref}
    status: canonical
    kind: sym(fact)
    assertion: "x"
  end produce
  using rule ""
  into @base:freddy-memory
end derive
