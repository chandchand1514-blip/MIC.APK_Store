-- MIC APK STORE: soft remove, restore, and admin-only permanent delete.
alter table public.apps add column if not exists deleted_at timestamptz;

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
  update public.apps set deleted_at = now()
  where id = p_app_id and deleted_at is null;
  if not found then raise exception 'App not found or already removed'; end if;
end;
$$;

create or replace function public.restore_mic_app(p_app_id bigint)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if lower(coalesce(auth.jwt() ->> 'email', '')) <> 'arbaajarbaaj122@gmail.com' then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  update public.apps set deleted_at = null, status = 'approved'
  where id = p_app_id and deleted_at is not null;
  if not found then raise exception 'Removed app not found'; end if;
end;
$$;

create or replace function public.permanently_delete_mic_app(p_app_id bigint)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if lower(coalesce(auth.jwt() ->> 'email', '')) <> 'arbaajarbaaj122@gmail.com' then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  delete from public.apps where id = p_app_id and deleted_at is not null;
  if not found then
    raise exception 'App must be in Removed Apps before permanent deletion';
  end if;
end;
$$;

revoke all on function public.delete_mic_app(bigint) from public;
revoke all on function public.restore_mic_app(bigint) from public;
revoke all on function public.permanently_delete_mic_app(bigint) from public;
grant execute on function public.delete_mic_app(bigint) to authenticated;
grant execute on function public.restore_mic_app(bigint) to authenticated;
grant execute on function public.permanently_delete_mic_app(bigint) to authenticated;
notify pgrst, 'reload schema';
