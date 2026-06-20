derive
  source
    match relation as r
    filter
      r.core.content.type equals sym(sibling_of)
    end filter
  end source
  produce @fact:has-sibling-{r.core.content.from.id}
    status: submitted
    kind: sym(fact)
    assertion: "{r.core.content.from.id} has a sibling: {r.core.content.to.id}."
    content
      object_ref: r.core.content.to
      predicate: sym(has_sibling)
      subject_ref: r.core.content.from
    end content
    confidence: dec(0.6)
  end produce
  using rule "Sibling relations are symmetric: a sibling_of edge implies a has_sibling fact."
  into @base:freddy-memory
end derive
