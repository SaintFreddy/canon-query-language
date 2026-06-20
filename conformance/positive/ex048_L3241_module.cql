%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match preference as p
  filter
    p.core.content.subject_ref references @entity:freddy
    p.core.content.polarity in [ sym(loves), sym(likes) ]
    p.core.content.strength is_not_none
    p.core.content.strength at_least dec(0.7)
  end filter
  order by p.core.content.strength descending
  return
    p.core.content.toward_text as topic
    p.core.content.strength as strength
  end return
end read
