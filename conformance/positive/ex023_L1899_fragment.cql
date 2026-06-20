validate @base:freddy-memory
  at conformance strict
  check rule sym(r)
    match fact as self
    where self.core.confidence at_least dec(0.5)
    assert_that self.core.confidence at_least dec(0.8)
    message "…"
    severity error
  end check
end validate
