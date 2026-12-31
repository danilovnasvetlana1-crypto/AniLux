alter table public.ani_members add column visible boolean not null default false,add column badge text default 'auto' check(badge in ('auto','Олд','Зритель','Сэнпай','Мастер','Без титула')),add column clan text check(length(trim(clan)) between 2 and 28);
grant update(visible,badge,clan) on public.ani_members to authenticated;
create table public.ani_likes(actor uuid references public.ani_members on delete cascade,target uuid references public.ani_members on delete cascade,primary key(actor,target),check(actor<>target));
create table public.ani_posts(id bigint generated always as identity primary key,actor uuid references public.ani_members on delete cascade not null,channel text,body text not null check(length(trim(body)) between 1 and 360),sent timestamptz default now());
alter table public.ani_likes enable row level security;
alter table public.ani_posts enable row level security;
revoke all on public.ani_likes,public.ani_posts from public,anon,authenticated;
create function public.ani_social(action text, arg text default '') returns jsonb language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid(); team text; dest uuid;
begin
select clan into strict team from public.ani_members where id=me and nick is not null;
if action='like' then
select id into strict dest from public.ani_members where visible and place=arg::bigint and id<>me;
delete from public.ani_likes where actor=me and target=dest;
if not found then insert into public.ani_likes values(me,dest);end if;
elsif action='count' then return (select to_jsonb(count(*)) from public.ani_likes where target=me);
elsif action='clans' then return coalesce((select jsonb_agg(t) from (select clan,count(*) as size from public.ani_members where clan is not null group by clan order by count(*) desc,clan limit 100)t),'[]');
elsif action in ('chat','team') then
if action='chat' then team:=null;elsif team is null then raise exception 'No clan';end if;
if length(trim(arg))>0 then
if exists(select from public.ani_posts where actor=me and sent>now()-interval '2 seconds') then raise exception 'Slow down';end if;
insert into public.ani_posts(actor,channel,body) values(me,team,trim(arg));end if;
return coalesce((select jsonb_agg(t) from (select p.id,m.nick,m.place,p.body,p.sent,p.actor=me as mine from public.ani_posts p join public.ani_members m on m.id=p.actor where p.channel is not distinct from team order by p.id desc limit 60)t),'[]');
end if;
return coalesce((select jsonb_agg(t) from (select m.nick,m.place,m.bio,m.theme,m.badge,m.seconds,m.days,m.avatar,m.id=me as mine,(select count(*) from public.ani_likes where target=m.id) as likes,exists(select from public.ani_likes where target=m.id and actor=me) as liked from public.ani_members m where m.visible and m.nick is not null and (action<>'find' or m.place=arg::bigint) order by m.place desc limit 12)t),'[]');
end $$;
revoke all on function public.ani_social(text,text) from public,anon;
grant execute on function public.ani_social(text,text) to authenticated;
create table public.ani_rooms(code uuid primary key default gen_random_uuid(),host uuid not null default auth.uid() references public.ani_members on delete cascade,anime text not null check(length(anime)<80),ep int default 0,pos int default 0,playing boolean default false,created timestamptz default now());
alter table public.ani_rooms enable row level security;
revoke all on public.ani_rooms from public,anon,authenticated;
grant insert(anime),select,update(ep,pos,playing),delete on public.ani_rooms to authenticated;
create policy host_only on public.ani_rooms for all to authenticated using(host=(select auth.uid())) with check(host=(select auth.uid()));
create function public.ani_room(token uuid) returns jsonb language sql security definer set search_path='' as $$
select jsonb_build_object('anime',anime,'ep',ep,'pos',pos,'playing',playing) from public.ani_rooms where code=token and created>now()-interval '6 hours' $$;
revoke all on function public.ani_room(uuid) from public,anon;
grant execute on function public.ani_room(uuid) to authenticated;
