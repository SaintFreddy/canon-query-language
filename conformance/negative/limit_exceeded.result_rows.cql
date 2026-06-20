# EXPECTED-CODE: limit_exceeded.result_rows
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  return
    f.id as id
  end return
end read
