--() { :; }; exec psql -f "$0" $@

\set target_gen 10

create temporary table initial_life (
    x integer not null,
    y integer not null
);

\copy initial_life(x, y) from pstdin

with recursive life(x, y, gen) as (
  select x, y, 0 from initial_life

  union all

  select
    candidates.x,
    candidates.y,
    candidates.gen + 1
  from (
    select distinct
      nx as x,
      ny as y,
      life.gen as gen,
      (bool_or(x = nx and y = ny) over (partition by nx, ny)) as alive,
      (count(*) filter (where x <> nx or y <> ny) over (partition by nx, ny))::integer as live_neighbors
    from life, lateral (
      select nx, ny
      from generate_series(life.x - 1, life.x + 1) nx, generate_series(life.y - 1, life.y + 1) ny 
    )
  ) candidates,
  lateral (select case when alive then live_neighbors in (2, 3) else live_neighbors = 3 end as next_alive)
  where candidates.gen < :target_gen
  and next_alive
),
generation as (
  select * from life where gen = :target_gen
),
dimensions as (
  select
    min(x) - 2 as xmin,
    max(x) + 2 as xmax,
    min(y) - 2 as ymin,
    max(y) + 2 as ymax
  from generation
),
grid as (
  select x, y
  from
  generate_series(
    (select xmin from dimensions),
    (select xmax from dimensions),
    1
  ) as x,
  generate_series(
    (select ymin from dimensions),
    (select ymax from dimensions),
    1
  ) as y
)
select
  grid.x,
  grid.y,
  case when generation is null then '' else '*' end as v
  from grid left join generation using (x, y)
  order by y desc

\crosstabview y x v x
