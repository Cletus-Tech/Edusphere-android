create table if not exists public.message_reactions (
  message_id uuid not null references public.messages(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  emoji text not null check (emoji in ('👍','❤️','😂','😮','😢','🙏')),
  created_at timestamptz not null default now(),
  primary key (message_id, user_id, emoji)
);

create index if not exists message_reactions_message_idx
  on public.message_reactions(message_id, created_at);

alter table public.message_reactions enable row level security;
grant select, insert, delete on public.message_reactions to authenticated;

create policy "Conversation members can view message reactions"
on public.message_reactions for select to authenticated
using (
  exists (
    select 1
    from public.messages m
    join public.conversation_members cm on cm.conversation_id = m.conversation_id
    where m.id = message_reactions.message_id
      and cm.user_id = (select auth.uid())
  )
);

create policy "Members can add their own message reactions"
on public.message_reactions for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (
    select 1
    from public.messages m
    join public.conversation_members cm on cm.conversation_id = m.conversation_id
    where m.id = message_reactions.message_id
      and cm.user_id = (select auth.uid())
      and m.deleted_at is null
  )
);

create policy "Users can remove their own message reactions"
on public.message_reactions for delete to authenticated
using (user_id = (select auth.uid()));

alter publication supabase_realtime add table public.message_reactions;
