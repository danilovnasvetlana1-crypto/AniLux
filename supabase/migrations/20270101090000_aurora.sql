alter table public.ani_posts add column publication boolean not null default false,
 add column parent bigint references public.ani_posts on delete cascade,
 add column moderated boolean not null default false;
create index ani_posts_actor_date on public.ani_posts(actor,sent desc);
create index ani_posts_parent on public.ani_posts(parent);
create table public.ani_feedback(
 post bigint references public.ani_posts on delete cascade,
 actor uuid references public.ani_members on delete cascade,
 kind text check(kind in ('heart','flag')),created timestamptz default now(),
 primary key(post,actor,kind));
alter table public.ani_feedback enable row level security;
revoke all on public.ani_feedback from public,anon,authenticated;
create table public.ani_signal(id smallint primary key,revision bigint not null default 0);
insert into public.ani_signal values(1,0);
alter table public.ani_signal enable row level security;
revoke all on public.ani_signal from public,anon,authenticated;
grant select on public.ani_signal to authenticated;
create policy signed_signal on public.ani_signal for select to authenticated using(true);
alter publication supabase_realtime add table public.ani_signal;
create function public.ani_signal_update() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.channel is null then update public.ani_signal set revision=revision+1 where id=1;end if;return new;
end $$;
revoke all on function public.ani_signal_update() from public,anon,authenticated;
create trigger on_ani_public_post after insert or update on public.ani_posts for each row execute function public.ani_signal_update();

create function public.ani_stream(feed boolean,thread bigint default null,msg text default '',target bigint default null,kind_in text default '') returns jsonb language plpgsql security definer set search_path='' as $$
declare me uuid:=auth.uid(); owner_id uuid;
begin
 perform 1 from public.ani_members where id=me and nick is not null for update;
 if not found then raise exception 'Sign in';end if;
 if thread is not null and (not feed or not exists(select 1 from public.ani_posts p where p.id=thread and p.publication and p.parent is null and not p.moderated and p.channel is null and not public.ani_hidden(me,p.actor))) then raise exception 'Unavailable';end if;
 if target is not null then
 select actor into strict owner_id from public.ani_posts p where p.id=target and p.publication=feed and p.channel is null and p.parent is not distinct from thread and not p.moderated and not public.ani_hidden(me,p.actor);
 if kind_in='hide' and (owner_id=me or (auth.jwt()->'app_metadata'->>'ani_moderator')='true') then
 update public.ani_posts set moderated=true where id=target;
 elsif kind_in in ('heart','flag') then
 if exists(select 1 from public.ani_feedback where actor=me and created>clock_timestamp()-interval '500 milliseconds') then raise exception 'Slow down';end if;
 if kind_in='heart' then delete from public.ani_feedback where actor=me and post=target and kind='heart';end if;
 if kind_in='flag' or not found then insert into public.ani_feedback(post,actor,kind) values(target,me,kind_in) on conflict do nothing;end if;
 else raise exception 'Denied';end if;
 elsif length(trim(msg))>0 then
 if exists(select 1 from public.ani_posts where actor=me and (sent>now()-interval '2 seconds' or (body=trim(msg) and sent>now()-interval '1 minute'))) then raise exception 'Slow down';end if;
 insert into public.ani_posts(actor,body,publication,parent) values(me,trim(msg),feed,thread);
 end if;
 return coalesce((select jsonb_agg(t) from (
 select p.id,m.nick,m.handle,m.place,p.body,p.sent,p.actor=me as mine,
 (select count(*) from public.ani_feedback f where f.post=p.id and kind='heart' and not public.ani_hidden(me,f.actor)) as hearts,
 exists(select 1 from public.ani_feedback f where f.post=p.id and f.actor=me and kind='heart') as liked,
 (select count(*) from public.ani_posts a where a.parent=p.id and not a.moderated and not public.ani_hidden(me,a.actor)) as replies
 from public.ani_posts p join public.ani_members m on m.id=p.actor where p.channel is null and p.publication=feed and p.parent is not distinct from thread and not p.moderated and not public.ani_hidden(me,p.actor)
 and not exists(select 1 from public.ani_feedback f where f.actor=me and f.post=p.id and kind='flag')
 order by p.id desc limit 60)t),'[]');
end $$;
revoke all on function public.ani_stream(boolean,bigint,text,bigint,text) from public,anon;
grant execute on function public.ani_stream(boolean,bigint,text,bigint,text) to authenticated;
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
return coalesce((select jsonb_agg(t) from (select p.id,m.nick,m.handle,m.place,p.body,p.sent,p.actor=me as mine from public.ani_posts p join public.ani_members m on m.id=p.actor where not p.publication and not p.moderated and not public.ani_hidden(me,p.actor) and p.channel is not distinct from team order by p.id desc limit 60)t),'[]');
end if;
return coalesce((select jsonb_agg(t) from (select m.nick,m.handle,m.place,m.bio,m.theme,m.frame,m.badge,m.seconds,m.days,m.avatar,m.id=me as mine,(select count(*) from public.ani_likes where target=m.id) as likes,exists(select from public.ani_likes where target=m.id and actor=me) as liked from public.ani_members m where m.visible and m.nick is not null and not public.ani_hidden(me,m.id) and (action<>'find' or m.place::text=arg or strpos(lower(m.nick),lower(arg))>0 or strpos(m.handle,lower(ltrim(arg,'@')))>0) order by (m.handle=lower(ltrim(arg,'@'))) desc,m.place desc limit 12)t),'[]');
end $$;
revoke all on function public.ani_social(text,text) from public,anon;
grant execute on function public.ani_social(text,text) to authenticated;
