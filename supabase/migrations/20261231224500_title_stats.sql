create function public.ani_title_stats(ids text[]) returns jsonb
language sql stable security definer set search_path='' as $$
with keys as (select distinct k from unnest(ids[1:5]) k where k ~ '^(shiki|list|vost|libria):[0-9]{1,10}$')
select jsonb_build_object(
'plays',(select coalesce(sum(plays),0) from public.ani_monthly where release_key in(select k from keys)),
'favorites',(select count(*) from public.ani_sync s where s.k='favorites' and exists(
 select 1 from jsonb_array_elements_text(case when jsonb_typeof(v)='array' then v else '[]' end) t(val)
 where (case when pg_input_is_valid(val,'jsonb') then val::jsonb->>'key' end) in(select k from keys)
)))
$$;
revoke all on function public.ani_title_stats(text[]) from public;
grant execute on function public.ani_title_stats(text[]) to authenticated,anon;
