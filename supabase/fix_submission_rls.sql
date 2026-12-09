-- MIC APK STORE: fix authenticated APK submission storage + apps table RLS
-- Run this in Supabase SQL Editor for project piisdmkaosdqezdnwcam.

-- Allow signed-in users to upload only into their own user folder.
drop policy if exists "MIC users upload own app files" on storage.objects;
create policy "MIC users upload own app files"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'MIC APK STORE'
  and (storage.foldername(name))[2] = auth.uid()::text
);

-- Allow users to read their own files if needed.
drop policy if exists "MIC users read own app files" on storage.objects;
create policy "MIC users read own app files"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'MIC APK STORE'
  and (storage.foldername(name))[2] = auth.uid()::text
);

-- Allow authenticated users to submit app rows only for themselves.
alter table public.apps enable row level security;
grant insert on table public.apps to authenticated;

drop policy if exists "MIC users submit their own apps" on public.apps;
create policy "MIC users submit their own apps"
on public.apps
for insert
to authenticated
with check (submitted_by = auth.uid());

notify pgrst, 'reload schema';
