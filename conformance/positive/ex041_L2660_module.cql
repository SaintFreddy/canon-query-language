%cql 1.1
%at ts(2026-06-20T00:00:00Z)
derive
  source
    match relation as r
    filter
      r.core.content.type equals sym(sibling_of)
      r.core.content.to references @entity:freddy
    end filter
  end source
  produce @fact:has-sibling-{r.core.content.from.id}
    status: submitted
    assertion: "{r.core.content.from.id} is a sibling of Freddy."
    content
      object_ref: @entity:freddy
      predicate: sym(sibling_of)
      subject_ref: r.core.content.from
    end content
    confidence: dec(0.95)
    kind: sym(fact)
  end produce
  using rule "Sibling relations are symmetric: if X is a sibling of Y then Y is a sibling of X."
  into @base:freddy-memory
end derive
