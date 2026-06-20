%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  match note as n
  filter
    lower(n.core.content.topic) equals "café"     # precomposed "café" equals decomposed "café" after NFC
  end filter
  return
    n.id as id
  end return
end read
