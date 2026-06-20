# EXPECTED-CODE: temporal.evaluation_instant_required
# CLASS: STATIC
# START: module
%cql 1.1
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.predicate equals sym(resides_in)
  end filter
  return
    f.id as id
  end return
end read
