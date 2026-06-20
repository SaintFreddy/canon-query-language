%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references $subject
    f.core.confidence at_least $min_confidence
  end filter
  return as canon
end read
