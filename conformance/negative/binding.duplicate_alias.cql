# EXPECTED-CODE: binding.duplicate_alias
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  return
    f.id as x
    f.core.kind as x
  end return
end read
