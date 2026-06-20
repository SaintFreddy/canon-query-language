# EXPECTED-CODE: limit_exceeded.wall_clock
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  return
    f.id as id
  end return
end read
