create or replace function public.ani_watch_top()
returns table (nick text, handle text, minutes bigint, mine boolean)
language sql stable security definer set search_path='' as $$
 select case when auth.uid() is not null then m.nick end,
        case when auth.uid() is not null then m.handle end,
        m.seconds/60,coalesce(m.id=auth.uid(),false)
 from public.ani_members m
 where m.visible and m.nick is not null and m.seconds>=60
 and (auth.uid() is null or not public.ani_hidden(auth.uid(),m.id))
 order by m.seconds desc,m.place asc limit 10
$$;
revoke all on function public.ani_watch_top() from public;
grant execute on function public.ani_watch_top() to authenticated,anon;
