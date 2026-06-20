%cql 1.1
%at ts(2026-06-20T00:00:00Z)
supersede @fact:dubai-residence
  with new @fact:residence-marina
    status: proposed
    assertion: "Freddy resides in Dubai Marina."
    content
      object_ref: @entity:dubai-marina
      predicate: sym(resides_in)
      subject_ref: @entity:freddy
    end content
    kind: sym(fact)
    temporal
      valid_from: date(2026-06-01)
      valid_to: none
    end temporal
  end with
  by @agent:freddy
  at now
  reason "User reported a move to Dubai Marina."
  into @base:freddy-memory
end supersede
