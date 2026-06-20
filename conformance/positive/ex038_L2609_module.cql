%cql 1.1
%at ts(2026-06-20T00:00:00Z)
transition @preference:concise-replies to proposed
  by @agent:curator
  at now
  into @base:freddy-memory
end transition

transition @preference:concise-replies to canonical
  by @agent:freddy
  at now
  reason "Confirmed by user."
  into @base:freddy-memory
end transition
