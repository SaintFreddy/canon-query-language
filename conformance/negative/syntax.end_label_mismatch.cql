# EXPECTED-CODE: syntax.end_label_mismatch
# CLASS: STATIC
# START: clause
filter
  all
    f.core.x equals int(1)
  end any
end filter
