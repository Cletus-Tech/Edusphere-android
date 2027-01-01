
create or replace function public.search_linkora_users(search_term text)
returns table (id uuid, username text, full_name text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.username, p.full_name
  from public.profiles p
  where auth.uid() is not null
    and p.id <> auth.uid()
    and length(trim(coalesce(search_term, ''))) >= 2
    and (
      p.username ilike '%' || trim(search_term) || '%'
      or p.full_name ilike '%' || trim(search_term) || '%'
    )
  order by p.username
  limit 30;
$$;

revoke all on function public.search_linkora_users(text) from public, anon;
grant execute on function public.search_linkora_users(text) to authenticated;

create or replace function public.create_direct_conversation(target_user_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  existing_id uuid;
  new_id uuid;
begin
  if caller_id is null then
    raise exception 'Authentication required';
  end if;
  if target_user_id is null or target_user_id = caller_id then
    raise exception 'Choose another Linkora user';
  end if;
  if not exists (select 1 from public.profiles p where p.id = target_user_id) then
    raise exception 'Linkora user not found';
  end if;

  select c.id into existing_id
  from public.conversations c
  where c.kind = 'direct'
    and exists (
      select 1 from public.conversation_members cm
      where cm.conversation_id = c.id and cm.user_id = caller_id
    )
    and exists (
      select 1 from public.conversation_members cm
      where cm.conversation_id = c.id and cm.user_id = target_user_id
    )
    and (select count(*) from public.conversation_members cm
         where cm.conversation_id = c.id) = 2
  order by c.created_at desc
  limit 1;

  if existing_id is not null then
    return existing_id;
  end if;

  insert into public.conversations(kind, created_by)
  values ('direct', caller_id)
  returning id into new_id;

  insert into public.conversation_members(conversation_id, user_id, role)
  values (new_id, caller_id, 'member'), (new_id, target_user_id, 'member');

  return new_id;
end;
$$;

revoke all on function public.create_direct_conversation(uuid) from public, anon;
grant execute on function public.create_direct_conversation(uuid) to authenticated;


create or replace function public.list_direct_conversations()
returns table (
  conversation_id uuid,
  other_user_id uuid,
  username text,
  full_name text,
  last_message text,
  last_message_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select c.id, other_member.user_id, p.username, p.full_name,
         latest.body, latest.created_at
  from public.conversations c
  join public.conversation_members mine
    on mine.conversation_id = c.id and mine.user_id = auth.uid()
  join public.conversation_members other_member
    on other_member.conversation_id = c.id and other_member.user_id <> auth.uid()
  join public.profiles p on p.id = other_member.user_id
  left join lateral (
    select m.body, m.created_at
    from public.messages m
    where m.conversation_id = c.id and m.deleted_at is null
    order by m.created_at desc
    limit 1
  ) latest on true
  where auth.uid() is not null and c.kind = 'direct'
  order by coalesce(latest.created_at, c.created_at) desc;
$$;
revoke all on function public.list_direct_conversations() from public, anon;
grant execute on function public.list_direct_conversations() to authenticated;
