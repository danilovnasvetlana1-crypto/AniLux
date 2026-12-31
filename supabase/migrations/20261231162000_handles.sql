alter table public.ani_members add column handle text;
update public.ani_members set handle='lux_'||replace(place::text,'-','n');
create function public.ani_handle_default() returns trigger language plpgsql set search_path='' as $$
begin
if new.handle is null then new.handle:='lux_'||replace(new.place::text,'-','n');end if;
return new;
end $$;
revoke all on function public.ani_handle_default from public,anon,authenticated;
create trigger ani_handle_default before insert on public.ani_members for each row execute function public.ani_handle_default();
alter table public.ani_members alter column handle set not null,add constraint ani_handle_shape check(handle ~ '^[a-z][a-z0-9_]{2,23}$' and (left(handle,4)<>'lux_' or handle='lux_'||replace(place::text,'-','n'))),add constraint ani_handle_unique unique(handle);
grant update(handle) on public.ani_members to authenticated;
alter table public.ani_members drop constraint ani_members_frame_check,add constraint ani_members_frame_check check(frame between 0 and 7),drop constraint ani_members_badge_check,add constraint ani_members_badge_check check(badge in ('auto','Олд','Зритель','Сэнпай','Мастер','Без титула','Новичок','Киноман','Хранитель','Легенда','Звезда','Странник'));
alter table public.ani_notes add column seen timestamptz;
create index ani_dialog on public.ani_notes(actor,target,id desc) where topic='dm';
create or replace function public.ani_social(action text, arg text default '') returns jsonb language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid(); team text; dest uuid;
begin
select clan into strict team from public.ani_members where id=me and nick is not null;
if action='like' then
select id into strict dest from public.ani_members where visible and not public.ani_hidden(me,id) and place=arg::bigint and id<>me;
delete from public.ani_likes where actor=me and target=dest;
if not found then insert into public.ani_likes values(me,dest);end if;
elsif action='count' then return (select to_jsonb(count(*)) from public.ani_likes where target=me);
elsif action='roster' then
return coalesce((select jsonb_agg(t) from (select m.nick,m.handle,m.place,m.seconds/60*5+m.days*10 as xp from public.ani_members m where m.clan=team and (m.visible or m.id=me) and not public.ani_hidden(me,m.id) order by xp desc,m.place limit 100)t),'[]');
elsif action='clans' then return coalesce((select jsonb_agg(t) from (select clan,count(*) as size,sum(seconds/60*5+days*10) as xp from public.ani_members where clan is not null group by clan order by xp desc,clan limit 100)t),'[]');
elsif action in ('chat','team') then
if action='chat' then team:=null;elsif team is null then raise exception 'No clan';end if;
if length(trim(arg))>0 then
if exists(select from public.ani_posts where actor=me and sent>now()-interval '2 seconds') then raise exception 'Slow down';end if;
insert into public.ani_posts(actor,channel,body) values(me,team,trim(arg));end if;
return coalesce((select jsonb_agg(t) from (select p.id,m.nick,m.handle,m.place,p.body,p.sent,p.actor=me as mine from public.ani_posts p join public.ani_members m on m.id=p.actor where not public.ani_hidden(me,p.actor) and p.channel is not distinct from team order by p.id desc limit 60)t),'[]');
end if;
return coalesce((select jsonb_agg(t) from (select m.nick,m.handle,m.place,m.bio,m.theme,m.frame,m.badge,m.seconds,m.days,m.avatar,m.id=me as mine,(select count(*) from public.ani_likes where target=m.id) as likes,exists(select from public.ani_likes where target=m.id and actor=me) as liked from public.ani_members m where m.visible and m.nick is not null and not public.ani_hidden(me,m.id) and (action<>'find' or m.place::text=arg or strpos(lower(m.nick),lower(arg))>0 or strpos(m.handle,lower(ltrim(arg,'@')))>0) order by (m.handle=lower(ltrim(arg,'@'))) desc,m.place desc limit 12)t),'[]');
end $$;
revoke all on function public.ani_social(text,text) from public,anon;
grant execute on function public.ani_social(text,text) to authenticated;

create or replace function public.ani_talk(op text,person bigint default null,anime text default '',msg text default '',rating int default null) returns jsonb language plpgsql security definer set search_path='' as $$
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
select coalesce(jsonb_agg(t),'[]') into result from (select m.place,m.nick,m.handle,a.kind,b.actor is not null as follows,
case when a.kind='follow' and b.actor is not null then (select count(*) from public.ani_notes n where n.topic='dm' and n.actor=m.id and n.target=me and n.seen is null) else 0 end as unread,
case when a.kind='follow' and b.actor is not null then (select left(n.body,90) from public.ani_notes n where n.topic='dm' and ((n.actor=m.id and n.target=me) or (n.actor=me and n.target=m.id)) order by n.id desc limit 1) end as preview from public.ani_members m left join public.ani_links a on a.actor=me and a.target=m.id left join public.ani_links b on b.actor=m.id and b.target=me and b.kind='follow' where (a.actor is not null or b.actor is not null) and (a.kind='block' or not public.ani_hidden(me,m.id)) order by unread desc,m.nick)t;return result;
elsif op='dm' then
select count(*)=2 into mutual from public.ani_links where kind='follow' and ((actor=me and target=other) or (actor=other and target=me));
if not mutual then raise exception 'Friends only';end if;
update public.ani_notes set seen=now() where target=me and actor=other and topic='dm' and seen is null;
elsif op='anime' and anime ~ '^(libria|vost|list|shiki):[0-9]+$' then
other:=null;
if rating is not null then insert into public.ani_notes(actor,topic,stars) values(me,anime,rating) on conflict(actor,topic) where stars is not null do update set stars=excluded.stars;end if;
else raise exception 'Invalid action';end if;
if trim(msg)<>'' then
if exists(select from public.ani_notes where actor=me and body is not null and sent>now()-interval '1 second') then raise exception 'Slow down';end if;
insert into public.ani_notes(actor,target,topic,body) values(me,other,case when op='dm' then 'dm' else anime end,msg);
end if;
select coalesce(jsonb_agg(t),'[]') into result from (select n.id,n.sent,m.place,m.nick,m.handle,n.body,n.actor=me as mine from public.ani_notes n join public.ani_members m on m.id=n.actor where n.body is not null and not public.ani_hidden(me,n.actor) and ((op='dm' and n.topic='dm' and ((n.actor=me and n.target=other) or (n.actor=other and n.target=me))) or (op='anime' and n.topic=anime and n.target is null)) order by n.id desc limit 80)t;
return jsonb_build_object('rows',result,'avg',(select round(avg(stars),1) from public.ani_notes where op='anime' and topic=anime),'own',(select stars from public.ani_notes where op='anime' and topic=anime and actor=me and stars is not null));
end $$;
revoke all on function public.ani_talk from public,anon;
grant execute on function public.ani_talk to authenticated;
