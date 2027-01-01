create or replace function public.ani_unrate(work text)
returns void language sql security definer set search_path = '' as $$
  delete from public.ani_notes
  where actor = auth.uid() and topic = work and stars is not null
    and body is null and target is null;
$$;
revoke all on function public.ani_unrate(text) from public, anon;
grant execute on function public.ani_unrate(text) to authenticated;

create or replace function public.ani_audience(ids text[]) returns jsonb language sql stable security definer set search_path='' as $$
with keys as (select distinct k from unnest(ids[1:5]) k where k ~ '^(shiki|libria|list|vost):[1-9][0-9]{0,9}$'),
ratings as (select distinct on (actor) stars from public.ani_notes where topic in (select k from keys) and stars is not null order by actor,sent desc,id desc)
select jsonb_build_object(
'viewers',(select count(distinct viewer) from public.ani_week_views where release_key in(select k from keys)),
'ratings',(select count(*) from ratings),'average',(select round(avg(stars),2) from ratings),
'distribution',(select coalesce(jsonb_agg(hist order by score),'[]'::jsonb)
  from (select stars as score, count(*) as count from ratings group by stars) hist),
'favorites',public.ani_title_stats(ids)->'favorites')
$$;
