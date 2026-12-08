-- MIC APK STORE: secure admin-only deletion of an app listing
-- Run this once in the Supabase SQL Editor for project piisdmkaosdqezdnwcam.

create or replace function public.delete_mic_app(p_app_id bigint)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if lower(coalesce(auth.jwt() ->> 'email', '')) <> 'arbaajarbaaj122@gmail.com' then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  delete from public.apps
  where id = p_app_id;

  if not found then
    raise exception 'App not found';
  end if;
end;
$$;

revoke all on function public.delete_mic_app(bigint) from public;
grant execute on function public.delete_mic_app(bigint) to authenticated;
