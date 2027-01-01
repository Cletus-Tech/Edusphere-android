create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  kind text not null default 'direct' check (kind in ('direct','group')),
  title text,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('member','admin')),
  joined_at timestamptz not null default now(),
  last_read_at timestamptz,
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 10000),
  created_at timestamptz not null default now(),
  edited_at timestamptz,
  deleted_at timestamptz
);

create index if not exists conversation_members_user_idx on public.conversation_members(user_id, joined_at desc);
create index if not exists messages_conversation_created_idx on public.messages(conversation_id, created_at desc);

alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;

grant select, insert on public.conversations to authenticated;
grant select, insert, update on public.conversation_members to authenticated;
grant select, insert, update on public.messages to authenticated;

create policy "Members can view conversations" on public.conversations for select to authenticated
using (exists (select 1 from public.conversation_members cm where cm.conversation_id = conversations.id and cm.user_id = (select auth.uid())));
create policy "Users can create conversations" on public.conversations for insert to authenticated
with check (created_by = (select auth.uid()));

create policy "Members can view participants" on public.conversation_members for select to authenticated
using (exists (select 1 from public.conversation_members own where own.conversation_id = conversation_members.conversation_id and own.user_id = (select auth.uid())));
create policy "Users can join a conversation they created" on public.conversation_members for insert to authenticated
with check (user_id = (select auth.uid()) and exists (select 1 from public.conversations c where c.id = conversation_members.conversation_id and c.created_by = (select auth.uid())));
create policy "Members can update own membership" on public.conversation_members for update to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "Members can read messages" on public.messages for select to authenticated
using (exists (select 1 from public.conversation_members cm where cm.conversation_id = messages.conversation_id and cm.user_id = (select auth.uid())));
create policy "Members can send messages as themselves" on public.messages for insert to authenticated
with check (sender_id = (select auth.uid()) and exists (select 1 from public.conversation_members cm where cm.conversation_id = messages.conversation_id and cm.user_id = (select auth.uid())));
create policy "Senders can edit own messages" on public.messages for update to authenticated
using (sender_id = (select auth.uid())) with check (sender_id = (select auth.uid()));

alter publication supabase_realtime add table public.messages;
