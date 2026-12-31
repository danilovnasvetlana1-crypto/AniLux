create unique index ani_unique_nick on public.ani_members(lower(trim(nick))) where nick is not null;
alter table public.ani_members add column frame int not null default 0 check(frame between 0 and 3);
grant update(frame) on public.ani_members to authenticated;
create table public.ani_sync(owner uuid references public.ani_members on delete cascade,k text check(length(k)<=260),v jsonb not null,primary key(owner,k));
alter table public.ani_sync enable row level security;
revoke all on public.ani_sync from public,anon,authenticated;
grant select,insert,update on public.ani_sync to authenticated;
create policy private_sync on public.ani_sync for all to authenticated using(owner=(select auth.uid())) with check(owner=(select auth.uid()));
create table public.ani_links(actor uuid references public.ani_members on delete cascade,target uuid references public.ani_members on delete cascade,kind text check(kind in ('follow','block')),primary key(actor,target),check(actor<>target));
create table public.ani_notes(id bigint generated always as identity primary key,actor uuid not null references public.ani_members on delete cascade,target uuid references public.ani_members on delete cascade,topic text not null check(length(topic)<=100),body text check(length(trim(body)) between 1 and 500),stars int check(stars between 1 and 10),sent timestamptz default now());
create unique index ani_score on public.ani_notes(actor,topic) where stars is not null;
alter table public.ani_links enable row level security;
alter table public.ani_notes enable row level security;
revoke all on public.ani_links,public.ani_notes from public,anon,authenticated;
create function public.ani_hidden(a uuid,b uuid) returns boolean language sql stable set search_path='' as $$select exists(select from public.ani_links where kind='block' and ((actor=a and target=b) or (actor=b and target=a)))$$;
revoke all on function public.ani_hidden from public,anon,authenticated;
create or replace function public.ani_social(action text, arg text default '') returns jsonb language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid(); team text; dest uuid;
begin
select clan into strict team from public.ani_members where id=me and nick is not null;
if action='like' then
select id into strict dest from public.ani_members where visible and not public.ani_hidden(me,id) and place=arg::bigint and id<>me;
delete from public.ani_likes where actor=me and target=dest;
if not found then insert into public.ani_likes values(me,dest);end if;
elsif action='count' then return (select to_jsonb(count(*)) from public.ani_likes where target=me);
elsif action='clans' then return coalesce((select jsonb_agg(t) from (select clan,count(*) as size from public.ani_members where clan is not null group by clan order by count(*) desc,clan limit 100)t),'[]');
elsif action in ('chat','team') then
if action='chat' then team:=null;elsif team is null then raise exception 'No clan';end if;
if length(trim(arg))>0 then
if exists(select from public.ani_posts where actor=me and sent>now()-interval '2 seconds') then raise exception 'Slow down';end if;
insert into public.ani_posts(actor,channel,body) values(me,team,trim(arg));end if;
return coalesce((select jsonb_agg(t) from (select p.id,m.nick,m.place,p.body,p.sent,p.actor=me as mine from public.ani_posts p join public.ani_members m on m.id=p.actor where not public.ani_hidden(me,p.actor) and p.channel is not distinct from team order by p.id desc limit 60)t),'[]');
end if;
return coalesce((select jsonb_agg(t) from (select m.nick,m.place,m.bio,m.theme,m.frame,m.badge,m.seconds,m.days,m.avatar,m.id=me as mine,(select count(*) from public.ani_likes where target=m.id) as likes,exists(select from public.ani_likes where target=m.id and actor=me) as liked from public.ani_members m where m.visible and m.nick is not null and not public.ani_hidden(me,m.id) and (action<>'find' or m.place::text=arg or strpos(lower(m.nick),lower(arg))>0) order by m.place desc limit 12)t),'[]');
end $$;
revoke all on function public.ani_social(text,text) from public,anon;
grant execute on function public.ani_social(text,text) to authenticated;

create function public.ani_talk(op text,person bigint default null,anime text default '',msg text default '',rating int default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid(); other uuid; mutual boolean; result jsonb;
begin
perform 1 from public.ani_members where id=me and nick is not null;
if not found then raise exception 'Profile required'; end if;
if person is not null then
select id into strict other from public.ani_members where place=person and id<>me;
if op='block' then
delete from public.ani_links where actor=other and target=me and kind='follow';
insert into public.ani_links values(me,other,'block') on conflict(actor,target) do update set kind='block';return 'true';
elsif op='remove' then delete from public.ani_links where actor=me and target=other;return 'true';
elsif op='report' then insert into public.ani_notes(actor,target,topic,body) values(me,other,'report',msg);return 'true';
end if;
if public.ani_hidden(me,other) then raise exception 'Blocked';end if;
if op='follow' and exists(select from public.ani_members where id=other and visible) then insert into public.ani_links values(me,other,'follow') on conflict do nothing;return 'true';end if;
end if;
if op='links' then
select coalesce(jsonb_agg(t),'[]') into result from (select m.place,m.nick,a.kind,b.actor is not null as follows from public.ani_members m left join public.ani_links a on a.actor=me and a.target=m.id left join public.ani_links b on b.actor=m.id and b.target=me and b.kind='follow' where (a.actor is not null or b.actor is not null) and (a.kind='block' or not public.ani_hidden(me,m.id)) order by m.nick)t;return result;
elsif op='dm' then
select count(*)=2 into mutual from public.ani_links where kind='follow' and ((actor=me and target=other) or (actor=other and target=me));
if not mutual then raise exception 'Friends only';end if;
elsif op='anime' and anime ~ '^(libria|vost|list|shiki):[0-9]+$' then
other:=null;
if rating is not null then insert into public.ani_notes(actor,topic,stars) values(me,anime,rating) on conflict(actor,topic) where stars is not null do update set stars=excluded.stars;end if;
else raise exception 'Invalid action';end if;
if trim(msg)<>'' then
if exists(select from public.ani_notes where actor=me and body is not null and sent>now()-interval '1 second') then raise exception 'Slow down';end if;
insert into public.ani_notes(actor,target,topic,body) values(me,other,case when op='dm' then 'dm' else anime end,msg);
end if;
select coalesce(jsonb_agg(t),'[]') into result from (select n.id,m.place,m.nick,n.body,n.actor=me as mine from public.ani_notes n join public.ani_members m on m.id=n.actor where n.body is not null and not public.ani_hidden(me,n.actor) and ((op='dm' and n.topic='dm' and ((n.actor=me and n.target=other) or (n.actor=other and n.target=me))) or (op='anime' and n.topic=anime and n.target is null)) order by n.id desc limit 80)t;
return jsonb_build_object('rows',result,'avg',(select round(avg(stars),1) from public.ani_notes where op='anime' and topic=anime),'own',(select stars from public.ani_notes where op='anime' and topic=anime and actor=me and stars is not null));
end $$;
revoke all on function public.ani_talk from public,anon;
grant execute on function public.ani_talk to authenticated;
