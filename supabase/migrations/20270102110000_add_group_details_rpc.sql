create or replace function public.get_group_conversation_details(p_conversation_id uuid)
returns table (
  conversation_id uuid,
  title text,
  created_by uuid,
  members jsonb
)
language sql
stable
security definer
set search_path = ''
as $$
  select c.id,
         c.title,
         c.created_by,
         coalesce((
           select jsonb_agg(
             jsonb_build_object(
               'id', cm.user_id,
               'username', p.username,
               'full_name', p.full_name,
               'role', cm.role
             ) order by case when cm.role = 'admin' then 0 else 1 end, p.username
           )
           from public.conversation_members cm
           join public.profiles p on p.id = cm.user_id
           where cm.conversation_id = c.id
         ), '[]'::jsonb)
  from public.conversations c
  where c.id = p_conversation_id
    and c.kind = 'group'
    and auth.uid() is not null
    and exists (
      select 1 from public.conversation_members mine
      where mine.conversation_id = c.id and mine.user_id = auth.uid()
    );
$$;

revoke all on function public.get_group_conversation_details(uuid) from public, anon;
grant execute on function public.get_group_conversation_details(uuid) to authenticated;
