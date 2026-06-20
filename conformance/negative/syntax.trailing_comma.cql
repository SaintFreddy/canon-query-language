# EXPECTED-CODE: syntax.trailing_comma
# CLASS: PARSE-FAIL
# START: clause
filter
  f.core.content.polarity in [ sym(loves), ]
end filter
