%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match any as f
  view effective
  return as canon
end read
