%cql 1.1
%at ts(2026-06-20T00:00:00Z)
retract @fact:wrong-birthplace
  by @agent:curator
  at now
  reason "Birthplace was recorded in error; corrected by user."
  into @base:freddy-memory
end retract
