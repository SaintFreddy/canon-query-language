read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing to project
  follow relation "works_on" incoming to collaborator
  filter
    collaborator.id not_equals @entity:freddy
  end filter
  return distinct
    collaborator.core.content.name as person
    project.core.content.name as via_project
  end return
end read
