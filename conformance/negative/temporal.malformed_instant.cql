# EXPECTED-CODE: temporal.malformed_instant
# CLASS: PARSE-FAIL
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  valid_at "2025-01-01"
  return
    f.id as id
  end return
end read
