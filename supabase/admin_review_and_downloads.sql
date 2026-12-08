-- MIC APK STORE: admin review, app details and download analytics
-- Run this complete script in Supabase SQL Editor for project piisdmkaosdqezdnwcam.

alter table public.apps
  add column if not exists apk_size_bytes bigint,
  add column if not exists apk_filename text,
  add column if not exists submitted_by_email text,
  add column if not exists submitted_by_name text,
  add column if not exists downloads bigint not null default 0,
  add column if not exists package_name text,
  add column if not exists version_code text,
  add column if not exists icon_url text,
  add column if not exists reviewed_at timestamptz,
  add column if not exists reviewed_by uuid,
  add column if not exists review_note text,
  add column if not exists created_at timestamptz not null default now();

alter table public.apps enable row level security;

-- Remove existing apps policies so older permissive rules cannot bypass review restrictions.
do $$
declare p record;
begin
  for p in select policyname from pg_policies
    where schemaname='public' and tablename='apps'
  loop
    execute format('drop policy if exists %I on public.apps',p.policyname);
  end loop;
end $$;

create policy "Public can read approved apps"
on public.apps for select to anon, authenticated
using (
  status = 'approved'
  or submitted_by = auth.uid()
  or lower(coalesce(auth.jwt()->>'email','')) = 'arbaajarbaaj122@gmail.com'
);

create policy "Users can submit their own apps"
on public.apps for insert to authenticated
with check (submitted_by = auth.uid() and status = 'pending');

-- Review changes only through the admin-only function below.
revoke update, delete on public.apps from anon, authenticated;

create or replace function public.review_mic_app(
  p_app_id bigint,
  p_status text,
  p_note text default null
) returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if lower(coalesce(auth.jwt()->>'email','')) <> 'arbaajarbaaj122@gmail.com' then
    raise exception 'Admin access required';
  end if;
  if p_status not in ('approved','rejected') then
    raise exception 'Invalid review status';
  end if;
  if p_status = 'rejected' and nullif(trim(coalesce(p_note,'')),'') is null then
    raise exception 'A rejection reason is required';
  end if;
  update public.apps
     set status = p_status,
         review_note = nullif(trim(coalesce(p_note,'')),''),
         reviewed_at = now(),
         reviewed_by = auth.uid()
   where id = p_app_id;
  if not found then raise exception 'App submission not found'; end if;
end;
$$;

revoke all on function public.review_mic_app(bigint,text,text) from public;
grant execute on function public.review_mic_app(bigint,text,text) to authenticated;

-- Count downloads through a controlled RPC; never accept a client-supplied counter value.
create or replace function public.increment_app_downloads(p_app_id bigint)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare new_count bigint;
begin
  update public.apps
     set downloads = coalesce(downloads,0) + 1
   where id = p_app_id and status = 'approved'
   returning downloads into new_count;
  if new_count is null then raise exception 'Approved app not found'; end if;
  return new_count;
end;
$$;

revoke all on function public.increment_app_downloads(bigint) from public;
grant execute on function public.increment_app_downloads(bigint) to anon, authenticated;

-- Helpful lookup indexes for the store and admin dashboard.
create index if not exists apps_status_created_at_idx on public.apps(status, created_at desc);
create index if not exists apps_submitted_by_created_at_idx on public.apps(submitted_by, created_at desc);
