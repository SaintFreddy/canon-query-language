read
  from @base:freddy-memory
  match preference as p
  filter
    p.core.content.subject_ref references @entity:freddy
    p.core.content.polarity in [ sym(loves), sym(likes) ]
  end filter
  order by p.core.content.strength descending
  return
    p.core.content.toward_text as topic
    p.core.content.polarity as polarity
  end return
end read
