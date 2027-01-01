create table public.ani_week_views(
 viewer uuid not null references auth.users(id) on delete cascade,
 release_key text not null,
 seen date not null default (now() at time zone 'UTC')::date,
 primary key(viewer,release_key)
);
alter table public.ani_week_views enable row level security;
revoke all on public.ani_week_views from public,anon,authenticated;
create index ani_week_recent on public.ani_week_views(seen,release_key);
create or replace function public.ani_play(release_id text) returns void language sql security definer set search_path='' as $$
insert into public.ani_monthly(period,release_key)
select date_trunc('month',now() at time zone 'UTC')::date,release_id
where auth.uid() is not null and release_id ~ '^(vost|libria):[1-9][0-9]{0,8}$'
on conflict(period,release_key) do update set plays=ani_monthly.plays+1;
insert into public.ani_week_views(viewer,release_key)
select auth.uid(),release_id
where auth.uid() is not null and release_id ~ '^(vost|libria):[1-9][0-9]{0,8}$'
on conflict(viewer,release_key) do update set seen=excluded.seen where ani_week_views.seen<excluded.seen;
$$;
revoke all on function public.ani_play(text) from public,anon;
grant execute on function public.ani_play(text) to authenticated;
create function public.ani_weekly() returns table(release_key text) language sql stable security definer set search_path='' as $$
select v.release_key from public.ani_week_views v where v.seen >= (now() at time zone 'UTC')::date-6
group by v.release_key order by count(*) desc,v.release_key limit 10
$$;
revoke all on function public.ani_weekly() from public;
grant execute on function public.ani_weekly() to anon,authenticated;
