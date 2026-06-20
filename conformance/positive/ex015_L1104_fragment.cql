supersede @fact:dubai-residence
  with new @fact:residence-marina
    status: proposed
    kind: sym(fact)
    assertion: "Freddy resides in Dubai Marina."
    content
      object_ref: @entity:dubai-marina
      predicate: sym(resides_in)
      subject_ref: @entity:freddy
    end content
  end with
  by @agent:freddy
  at now
  reason "User moved."
  into @base:freddy-memory
end supersede
