# EXPECTED-CODE: limit_exceeded.nodes_visited
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "knows" outgoing to a
  return
    a.id as id
  end return
end read
