# EXPECTED-CODE: limit_exceeded.follow_depth
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing to a
  return
    a.id as id
  end return
end read
