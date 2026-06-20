%cql 1.1
%at ts(2026-06-20T00:00:00Z)
reject @fact:rumor
  by @agent:curator
  at now
  reason "No corroborating source."
  into @base:freddy-memory
end reject
