read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    any
      f.core.content.predicate equals sym(resides_in)
      f.core.content.predicate equals sym(works_in)
      f.core.content.predicate equals sym(born_in)
    end any
    f.core.confidence at_least dec(0.7)
  end filter
  order by f.core.salience descending
  limit int(20)
  return as canon
end read
