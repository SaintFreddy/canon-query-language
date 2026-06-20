# EXPECTED-CODE: binding.reserved_word_identifier
# CLASS: STATIC
# START: fragment
read
  from @base:freddy-memory
  match fact as candidate
  filter
    candidate.core.confidence at_least dec(0.7)
  end filter
  return
    candidate.id as id
  end return
end read
