read
  from @base:freddy-memory
  match fact as a
  match fact as b
  filter
    a.core.content.subject_ref equals b.core.content.subject_ref
    a.core.content.predicate equals sym(born_in)
    b.core.content.predicate equals sym(resides_in)
  end filter
end read
