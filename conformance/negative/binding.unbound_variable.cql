# EXPECTED-CODE: binding.unbound_variable
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  return
    g.id as id
  end return
end read
