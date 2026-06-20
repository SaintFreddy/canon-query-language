%cql 1.1
assert @preference:concise-replies
  status: proposed
  assertion: "Freddy prefers concise replies."
  content
    polarity: sym(likes)
    scope: "in chat"
    subject_ref: @entity:freddy
    toward_text: "concise replies"
  end content
  kind: sym(preference)
  provenance
    at: ts(2026-06-20T09:00:00Z)
    by: @agent:claude-opus-4-8
    method: sym(extracted)
    sources: [ @trace:session-1002 ]
  end provenance
  into @base:freddy-memory
end assert
