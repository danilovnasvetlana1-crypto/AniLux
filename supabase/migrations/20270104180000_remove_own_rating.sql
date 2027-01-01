create or replace function public.ani_unrate(work text)
returns void language sql security definer set search_path = '' as $$
  delete from public.ani_notes
  where actor = auth.uid() and topic = work and stars is not null
    and body is null and target is null;
$$;
revoke all on function public.ani_unrate(text) from public, anon;
grant execute on function public.ani_unrate(text) to authenticated;
