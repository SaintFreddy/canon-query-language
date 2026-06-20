# EXPECTED-CODE: syntax.statement_separator
# CLASS: PARSE-FAIL
# START: fragment
read
  from @base:freddy-memory
  match fact as f
  return
    f.id as id
  end return
end read ;
