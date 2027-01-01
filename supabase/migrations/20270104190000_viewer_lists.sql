create or replace function public.ani_audience(ids text[]) returns jsonb language sql stable security definer set search_path='' as $$
with keys as (select distinct k from unnest(ids[1:5]) k where k ~ '^(shiki|libria|list|vost):[1-9][0-9]{0,9}$'),
-- Each library is stored newest first. Count at most one state per viewer.
entries as (
  select s.owner, entry.ord,
         case when pg_input_is_valid(entry.val,'jsonb') then entry.val::jsonb end as item
  from public.ani_sync s
  cross join lateral jsonb_array_elements_text(case when jsonb_typeof(s.v)='array' then s.v else '[]'::jsonb end)
    with ordinality as entry(val,ord)
  where s.k='shelves'
),
latest as (
 select distinct on (owner) owner, item->>'state' as state from entries
 where item->>'key' in(select k from keys) order by owner,ord
),
ratings as (select distinct on (actor) stars from public.ani_notes where topic in (select k from keys) and stars is not null order by actor,sent desc,id desc)
select jsonb_build_object(
'lists',(select jsonb_build_object(
  'planned',count(*) filter(where state='Планирую'),
  'watching',count(*) filter(where state='Смотрю'),
  'completed',count(*) filter(where state='Просмотрено'),
  'on_hold',count(*) filter(where state='Отложено'),
  'dropped',count(*) filter(where state='Брошено')
) from latest),
'viewers',(select count(distinct viewer) from public.ani_week_views where release_key in(select k from keys)),
'ratings',(select count(*) from ratings),'average',(select round(avg(stars),2) from ratings),
'distribution',(select coalesce(jsonb_agg(hist order by score),'[]'::jsonb)
  from (select stars as score, count(*) as count from ratings group by stars) hist),
'favorites',public.ani_title_stats(ids)->'favorites')
$$;
