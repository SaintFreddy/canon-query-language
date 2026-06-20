# EXPECTED-CODE: limit_exceeded.regex
# CLASS: STATIC
# START: clause
filter
  f.core.assertion matches "(a+)+"
end filter
