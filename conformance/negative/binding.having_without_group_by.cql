# EXPECTED-CODE: binding.having_without_group_by
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  having
    count(f) at_least int(1)
  end having
  return
    f.id as id
  end return
end read
