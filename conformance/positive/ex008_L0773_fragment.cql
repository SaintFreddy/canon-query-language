read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing as e to project
  filter
    project.kind equals sym(entity)
  end filter
  return
    project.core.content.name as project_name
  end return
end read
