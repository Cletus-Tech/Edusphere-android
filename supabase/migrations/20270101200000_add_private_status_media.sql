alter table public.status_updates
  drop constraint if exists status_updates_status_type_check;

alter table public.status_updates
  add constraint status_updates_status_type_check
  check (status_type in ('text', 'image', 'video'));

alter table public.status_updates
  add column if not exists media_path text,
  add column if not exists caption text;

alter table public.status_updates
  drop constraint if exists status_updates_media_check;

alter table public.status_updates
  add constraint status_updates_media_check
  check (
    (status_type = 'text' and media_path is null) or
    (status_type in ('image', 'video') and media_path is not null)
  );

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'status-media',
  'status-media',
  false,
  52428800,
  array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/quicktime']
)
on conflict (id) do update
set public = false,
    file_size_limit = 52428800,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Users upload own status media" on storage.objects;
create policy "Users upload own status media"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'status-media'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

drop policy if exists "Users read own status media" on storage.objects;
create policy "Users read own status media"
on storage.objects for select to authenticated
using (
  bucket_id = 'status-media'
  and owner_id = (select auth.uid()::text)
);

drop policy if exists "Users delete own status media" on storage.objects;
create policy "Users delete own status media"
on storage.objects for delete to authenticated
using (
  bucket_id = 'status-media'
  and owner_id = (select auth.uid()::text)
);
