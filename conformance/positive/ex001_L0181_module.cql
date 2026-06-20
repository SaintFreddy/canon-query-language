%cql 1.1
%at ts(2026-06-20T00:00:00Z)
# Find Freddy's current city.
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy   # inline comment
    f.core.content.predicate equals sym(resides_in)
  end filter
  return
    f.core.content.object_ref as city
  end return
end read
