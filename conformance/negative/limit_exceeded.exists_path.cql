# EXPECTED-CODE: limit_exceeded.exists_path
# CLASS: STATIC
# START: clause
filter
  exists_path(@entity:a, @entity:b, "knows") equals bool(true)
end filter
