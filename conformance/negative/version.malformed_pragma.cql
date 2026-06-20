# EXPECTED-CODE: version.malformed_pragma
# CLASS: PARSE-FAIL
# START: module
%cql 1.01
read
  from @base:freddy-memory
  match fact as f
  return
    f.id as id
  end return
end read
