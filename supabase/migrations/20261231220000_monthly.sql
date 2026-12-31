create table public.ani_monthly (period date, release_key text, plays bigint not null default 1, primary key(period,release_key));
alter table public.ani_monthly enable row level security;
revoke all on public.ani_monthly from public,authenticated,anon;
create function public.ani_play(release_id text) returns void language sql security definer set search_path='' as $$
insert into public.ani_monthly(period,release_key)
select date_trunc('month',now() at time zone 'UTC')::date,release_id
where auth.uid() is not null and release_id ~ '^(vost|libria):[1-9][0-9]{0,8}$'
on conflict(period,release_key) do update set plays=ani_monthly.plays+1
$$;
revoke all on function public.ani_play(text) from public,anon;
grant execute on function public.ani_play(text) to authenticated;
create function public.ani_charts(lifetime boolean) returns table(release_key text) language sql stable security definer set search_path='' as $$
select m.release_key from public.ani_monthly m where lifetime or period=date_trunc('month',now() at time zone 'UTC')::date group by m.release_key order by sum(plays) desc,m.release_key limit 10
$$;
revoke all on function public.ani_charts(boolean) from public;
grant execute on function public.ani_charts(boolean) to anon,authenticated;
