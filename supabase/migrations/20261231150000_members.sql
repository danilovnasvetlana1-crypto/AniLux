create table public.ani_members(
 id uuid primary key references auth.users on delete cascade,
 place bigint generated always as identity unique,
 nick text check(length(trim(nick)) between 2 and 24),
 bio text check(length(trim(bio)) between 1 and 180),
 avatar text check(length(avatar) between 1 and 140000),
 theme int default 0 check(theme between 0 and 5),
 days int not null default 0, last_day date, seconds bigint not null default 0,
 last_tick timestamptz not null default now());
alter table public.ani_members enable row level security;
revoke all on public.ani_members from public,anon,authenticated;
grant select,update(nick,bio,avatar,theme) on public.ani_members to authenticated;
create policy own_read on public.ani_members for select to authenticated using(id=(select auth.uid()));
create policy own_edit on public.ani_members for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));
create function public.ani_enrol() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.email_confirmed_at is not null and not exists(select from public.ani_members where id=new.id) then
 insert into public.ani_members(id) values(new.id);
 end if;
 return new;
end $$;
revoke all on function public.ani_enrol() from public,anon,authenticated;
create trigger ani_confirm after insert or update of email_confirmed_at on auth.users for each row execute function public.ani_enrol();
insert into public.ani_members(id) select id from auth.users where email_confirmed_at is not null order by email_confirmed_at,id;
create function public.ani_visit(watched int default 0) returns public.ani_members language plpgsql security definer set search_path='' as $$
declare r public.ani_members; d date := (now() at time zone 'UTC')::date;
begin
 update public.ani_members set days=days+case when last_day is distinct from d then 1 else 0 end,last_day=d,
 seconds=seconds+least(greatest(watched,0),30,greatest(0,floor(extract(epoch from now()-last_tick))::int)),
 last_tick=case when watched>0 then now() else last_tick end where id=auth.uid() returning * into strict r;
 return r;
end $$;
revoke all on function public.ani_visit(int) from public,anon;
grant execute on function public.ani_visit(int) to authenticated;
