%cql 1.1
%at ts(2026-06-20T00:00:00Z)
read
  from @base:freddy-memory
  start with @entity:freddy as f
  follow relation "works_on" outgoing as e to project
  filter
    project.core.confidence at_least dec(0.5)
    any
      project.core.content.status equals sym(active)
      project.core.content.status equals sym(planned)
    end any
  end filter
  view effective
  valid_at date(2026-06-01)
  recorded_at ts(2026-06-15T00:00:00Z)
  group by project.core.content.status
  having
    count(project) at_least int(1)
  end having
  order by count(project) descending
  limit int(20)
  offset int(0)
  return
    project.core.content.status as status
    count(project) as n
  end return
end read
