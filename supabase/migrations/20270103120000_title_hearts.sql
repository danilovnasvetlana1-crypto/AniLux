create table public.ani_hearts (
 actor uuid not null references auth.users on delete cascade,
 title text not null check(title ~ '^(shiki|libria|list|vost):[1-9][0-9]{0,9}$'),
 primary key(actor,title)
);
create index ani_hearts_title on public.ani_hearts(title);
alter table public.ani_hearts enable row level security;
revoke all on public.ani_hearts from public,anon,authenticated;
create function public.ani_react(work text,desired boolean default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid();
begin
 if work is null or work !~ '^(shiki|libria|list|vost):[1-9][0-9]{0,9}$' then raise exception 'invalid work';end if;
 if desired is not null then
 if me is null then raise exception 'sign in';end if;
 if desired then insert into public.ani_hearts values(me,work) on conflict do nothing;
 else delete from public.ani_hearts where actor=me and title=work;end if;
 end if;
 return jsonb_build_object('liked',exists(select from public.ani_hearts where title=work and actor=me),'likes',(select count(*) from public.ani_hearts where title=work));
end $$;
create function public.ani_audience(ids text[]) returns jsonb language sql stable security definer set search_path='' as $$
with keys as (select distinct k from unnest(ids[1:5]) k where k ~ '^(shiki|libria|list|vost):[1-9][0-9]{0,9}$'),
ratings as (select distinct on (actor) stars from public.ani_notes where topic in (select k from keys) and stars is not null order by actor,sent desc,id desc)
select jsonb_build_object(
'viewers',(select count(distinct viewer) from public.ani_week_views where release_key in(select k from keys)),
'ratings',(select count(*) from ratings),'average',(select round(avg(stars),2) from ratings),
'favorites',public.ani_title_stats(ids)->'favorites')
$$;
revoke all on function public.ani_audience(text[]),public.ani_react(text,boolean) from public;
grant execute on function public.ani_audience(text[]),public.ani_react(text,boolean) to anon,authenticated;
