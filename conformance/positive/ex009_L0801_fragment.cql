read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    any
      f.core.content.predicate equals sym(resides_in)
      f.core.content.predicate equals sym(works_in)
    end any
    f.core.confidence at_least dec(0.7)
  end filter
  view effective
  valid_at date(2025-01-01)
end read
