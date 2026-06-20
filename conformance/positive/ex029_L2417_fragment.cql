read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
  end filter
  valid_at ts(2026-05-15T00:00:00Z)     # world-truth axis, NOT the belief axis of 19.5
  return as canon
end read
