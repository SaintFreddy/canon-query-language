# EXPECTED-CODE: binding.self_out_of_scope
# CLASS: STATIC
# START: clause
filter
  self.core.x is_none
end filter
