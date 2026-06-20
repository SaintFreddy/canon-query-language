read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
  end filter
  recorded_at ts(2026-05-15T00:00:00Z)
  return as canon
end read
