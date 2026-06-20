%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    f.core.content.predicate equals sym(resides_in)
  end filter
  return
    f.core.content.object_ref as city
    f.core.confidence as confidence
  end return
end read
