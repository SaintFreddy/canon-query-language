# EXPECTED-CODE: limit_exceeded.aggregation_cardinality
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  group by f.core.content.predicate
  return
    f.core.content.predicate as p
    count(f) as n
  end return
end read
