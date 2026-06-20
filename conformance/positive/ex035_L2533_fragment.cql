read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
    not
      any
        f.core.content.predicate equals sym(rumor)
        f.core.confidence less_than dec(0.3)
      end any
    end not
  end filter
  return as canon
end read
