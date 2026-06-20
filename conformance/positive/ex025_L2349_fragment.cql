read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing to project
  return
    project.core.content.name as project
  end return
end read
