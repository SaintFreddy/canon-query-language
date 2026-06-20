%cql 1.1
validate @base:freddy-memory
  at conformance strict
  check rule sym(residence_needs_source)
    match fact as self
    where self.core.content.predicate equals sym(resides_in)
    assert_that self.core.provenance.sources is_not_none
    message "Residence facts must cite a source."
    severity error
  end check
end validate
