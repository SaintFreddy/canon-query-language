filter
  not
    any
      f.core.content.predicate equals sym(rumor)
      f.core.confidence less_than dec(0.3)
    end any
  end not
end filter
