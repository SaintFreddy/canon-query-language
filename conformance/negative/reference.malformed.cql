# EXPECTED-CODE: reference.malformed
# CLASS: PARSE-FAIL
# START: fragment
read
  from @base
  match fact as f
  return
    f.id as id
  end return
end read
