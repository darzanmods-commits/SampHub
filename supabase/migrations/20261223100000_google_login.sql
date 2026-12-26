-- Login Google menggantikan username/password. Semua pengguna wajib login.
-- Script dan pengumuman hanya dapat dibaca pengguna terautentikasi.

drop policy if exists "scripts are public" on public.scripts;
create policy "scripts are authed" on public.scripts for select to authenticated
  using (not (select public.device_blocked()));

drop policy if exists "active announcements are public" on public.announcements;
create policy "active announcements are authed" on public.announcements for select to authenticated
  using (expires_at > now() and not (select public.device_blocked()));

-- Mempromosikan akun Google (sudah ada di auth.users) menjadi admin atau developer.
create function public.create_admin_by_email(p_email text, p_role text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid;
begin
  if not public.is_developer() then raise exception 'forbidden'; end if;
  if p_role not in ('admin', 'developer') then raise exception 'invalid_role'; end if;
  select id into v_uid from auth.users where lower(email) = lower(p_email);
  if not found then raise exception 'not_found'; end if;
  insert into public.admins (user_id, username, role)
  values (v_uid, split_part(lower(p_email), '@', 1), p_role)
  on conflict (user_id) do update set role = excluded.role;
end $$;

revoke execute on function public.create_admin_by_email(text, text) from public, anon;
grant execute on function public.create_admin_by_email(text, text) to authenticated;
