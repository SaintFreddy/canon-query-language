# EXPECTED-CODE: limit_exceeded.degree
# CLASS: STATIC
# START: clause
filter
  degree(@entity:freddy, either) at_least int(1)
end filter
