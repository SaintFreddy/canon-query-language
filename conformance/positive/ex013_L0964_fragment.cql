assert @fact:rumor
  status: submitted
  kind: sym(fact)
  assertion: "A competitor may be raising a round."
  confidence: dec(0.3)
  provenance
    by: @agent:extractor
    method: sym(extracted)
    sources: [ @trace:s-991 ]
  end provenance
  into @base:freddy-memory
end assert
