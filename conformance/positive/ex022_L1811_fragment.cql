validate @base:freddy-memory
  at conformance governed
  check rule sym(high_confidence_residence)
    match fact as self
    where self.core.content.predicate equals sym(resides_in)
    assert_that self.core.confidence at_least dec(0.8)
    message "Residence facts should be high-confidence."
    severity warning
  end check
end validate
