# EXPECTED-CODE: syntax.not_group_arity
# CLASS: PARSE-FAIL
# START: clause
filter
  not
    f.core.a equals int(1)
    f.core.b equals int(2)
  end not
end filter
