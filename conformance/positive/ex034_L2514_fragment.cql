read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.confidence at_least dec(0.5)
    f.core.confidence at_most dec(0.9)
  end filter
  return
    f.id as id
    f.core.confidence as confidence
  end return
end read
