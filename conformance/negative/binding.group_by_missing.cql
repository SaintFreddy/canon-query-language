# EXPECTED-CODE: binding.group_by_missing
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match preference as p
  group by p.core.content.polarity
  return
    p.core.confidence as conf
  end return
end read
