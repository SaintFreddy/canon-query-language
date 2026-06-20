# EXPECTED-CODE: syntax.unexpected_token
# CLASS: PARSE-FAIL
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  WHERE f.core.confidence at_least dec(0.7)
  return
    f.id as id
  end return
end read
