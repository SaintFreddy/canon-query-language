# EXPECTED-CODE: syntax.return_shape_with_items
# CLASS: PARSE-FAIL
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  return as canon
    f.id as id
  end return
end read
