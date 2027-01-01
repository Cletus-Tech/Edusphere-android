-- Group conversations and secure membership-aware RPCs.
create or replace function public.create_group_conversation(
  p_title text,
  p_member_ids uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  clean_title text := trim(coalesce(p_title, ''));
  group_id uuid;
  member_count integer;
begin
  if caller_id is null then
    raise exception 'Authentication required';
  end if;
  if char_length(clean_title) < 2 or char_length(clean_title) > 60 then
    raise exception 'Group name must be between 2 and 60 characters';
  end if;
  if p_member_ids is null then
    raise exception 'Choose at least one person';
  end if;

  select count(distinct member_id)::integer
    into member_count
  from unnest(p_member_ids || array[caller_id]) as members(member_id)
  where member_id is not null;

  if member_count < 2 or member_count > 256 then
    raise exception 'A group must have between 2 and 256 members';
  end if;

  if exists (
    select 1
    from unnest(p_member_ids || array[caller_id]) as members(member_id)
    left join public.profiles p on p.id = members.member_id
    where p.id is null
  ) then
    raise exception 'One or more selected users could not be found';
  end if;

  insert into public.conversations(kind, title, created_by)
  values ('group', clean_title, caller_id)
  returning id into group_id;

  insert into public.conversation_members(conversation_id, user_id, role)
  select group_id, members.member_id,
         case when members.member_id = caller_id then 'admin' else 'member' end
  from (
    select distinct member_id
    from unnest(p_member_ids || array[caller_id]) as ids(member_id)
    where member_id is not null
  ) as members;

  return group_id;
end;
$$;

revoke all on function public.create_group_conversation(text, uuid[]) from public, anon;
grant execute on function public.create_group_conversation(text, uuid[]) to authenticated;

create or replace function public.list_group_conversations()
returns table (
  conversation_id uuid,
  title text,
  member_count bigint,
  last_message text,
  last_message_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select c.id,
         c.title,
         (select count(*) from public.conversation_members cm
          where cm.conversation_id = c.id) as member_count,
         latest.body,
         latest.created_at
  from public.conversations c
  join public.conversation_members mine
    on mine.conversation_id = c.id and mine.user_id = auth.uid()
  left join lateral (
    select m.body, m.created_at
    from public.messages m
    where m.conversation_id = c.id and m.deleted_at is null
    order by m.created_at desc
    limit 1
  ) latest on true
  where auth.uid() is not null and c.kind = 'group'
  order by coalesce(latest.created_at, c.created_at) desc;
$$;

revoke all on function public.list_group_conversations() from public, anon;
grant execute on function public.list_group_conversations() to authenticated;
