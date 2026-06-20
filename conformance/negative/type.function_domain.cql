# EXPECTED-CODE: type.function_domain
# CLASS: STATIC
# START: clause
filter
  substring("abc", int(0), int(2)) equals "ab"
end filter
