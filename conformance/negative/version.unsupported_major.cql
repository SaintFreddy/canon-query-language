# EXPECTED-CODE: version.unsupported_major
# CLASS: STATIC
# START: module
%cql 2.0
read
  from @base:freddy-memory
  match fact as f
  valid_at ts(2026-06-20T00:00:00Z)
  return
    f.id as id
  end return
end read
