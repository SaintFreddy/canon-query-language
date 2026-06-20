read
  from @base:freddy-memory
  match preference as p
  group by p.core.content.polarity
  order by count(p) descending
  return
    p.core.content.polarity as polarity
    count(p) as n
  end return
end read
