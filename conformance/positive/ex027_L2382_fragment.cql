read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    f.core.content.predicate equals sym(resides_in)
  end filter
  valid_at date(2025-01-01)
  return
    f.core.content.object_ref as city
  end return
end read
