create table if not exists public.status_updates (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  content text not null check (char_length(content) between 1 and 250),
  status_type text not null default 'text' check (status_type = 'text'),
  audience text not null default 'private' check (audience = 'private'),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);

create index if not exists status_updates_user_created_idx
  on public.status_updates (user_id, created_at desc);

alter table public.status_updates enable row level security;

drop policy if exists "Users can read their own active statuses" on public.status_updates;
create policy "Users can read their own active statuses"
  on public.status_updates for select to authenticated
  using (auth.uid() = user_id and expires_at > now());

drop policy if exists "Users can create their own statuses" on public.status_updates;
create policy "Users can create their own statuses"
  on public.status_updates for insert to authenticated
  with check (auth.uid() = user_id and expires_at > now());

drop policy if exists "Users can delete their own statuses" on public.status_updates;
create policy "Users can delete their own statuses"
  on public.status_updates for delete to authenticated
  using (auth.uid() = user_id);

grant select, insert, delete on public.status_updates to authenticated;
