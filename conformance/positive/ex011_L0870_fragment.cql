# Lossless export of Freddy's effective facts as a portable .canon fragment.
read
  from @base:freddy-memory
  match fact as f
  filter
    f.core.content.subject_ref references @entity:freddy
  end filter
  return as canon
end read
