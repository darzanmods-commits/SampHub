-- Foto preview script, pengumuman (inbox), dan pemblokiran perangkat.

alter table public.scripts
  add column image_url text check (image_url ~ '^https://[^[:space:]]+$' and char_length(image_url) <= 2000);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('previews', 'previews', true, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'image/gif']);

create policy "admins read previews" on storage.objects for select to authenticated
  using (bucket_id = 'previews' and (select public.is_admin()));
create policy "admins upload previews" on storage.objects for insert to authenticated
  with check (bucket_id = 'previews' and (select public.is_admin()));
create policy "admins delete previews" on storage.objects for delete to authenticated
  using (bucket_id = 'previews' and (select public.is_admin()));

-- Perangkat yang pernah membuka aplikasi. Hanya diakses lewat fungsi di bawah.
create table public.devices (
  id text primary key check (id ~ '^[A-Za-z0-9-]{8,64}$'),
  model text not null default '',
  app_version text not null default '',
  username text,
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  blocked_at timestamptz,
  reason text check (char_length(reason) <= 500)
);
create index devices_last_seen_idx on public.devices (last_seen desc);
alter table public.devices enable row level security;
revoke all on public.devices from anon, authenticated;

-- ID perangkat dikirim aplikasi lewat header x-device-id.
create function public.request_device() returns text
language sql stable set search_path = ''
as $$ select nullif(current_setting('request.headers', true), '')::json ->> 'x-device-id' $$;

create function public.device_blocked() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.devices where id = public.request_device() and blocked_at is not null
  )
$$;

-- Perangkat yang diblokir tidak menerima daftar script.
drop policy "scripts are public" on public.scripts;
create policy "scripts are public" on public.scripts for select to anon, authenticated
  using (not (select public.device_blocked()));

-- Dipanggil setiap aplikasi dibuka. Mengembalikan alasan blokir, atau null.
create function public.check_in(p_device text, p_model text, p_version text) returns text
language plpgsql security definer set search_path = '' as $$
declare
  v_username text;
  v_reason text;
begin
  select username into v_username from public.admins where user_id = (select auth.uid());
  insert into public.devices as d (id, model, app_version, username)
  values (p_device, left(coalesce(p_model, ''), 80), left(coalesce(p_version, ''), 20), v_username)
  on conflict (id) do update set
    model = excluded.model,
    app_version = excluded.app_version,
    username = coalesce(excluded.username, d.username),
    last_seen = now()
  returning case when d.blocked_at is not null then coalesce(d.reason, '') end into v_reason;
  return v_reason;
end $$;

create function public.list_devices()
returns table (id text, model text, app_version text, username text, last_seen timestamptz, blocked boolean, reason text)
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_developer() then raise exception 'forbidden'; end if;
  return query
    select d.id, d.model, d.app_version, d.username, d.last_seen, d.blocked_at is not null, d.reason
    from public.devices d
    order by (d.blocked_at is not null) desc, d.last_seen desc
    limit 1000;
end $$;

-- p_reason diisi untuk memblokir, null untuk memulihkan akses.
create function public.set_device_block(p_id text, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_developer() then raise exception 'forbidden'; end if;
  if p_reason is not null then
    if char_length(btrim(p_reason)) not between 1 and 500 then raise exception 'invalid_reason'; end if;
    -- Developer tidak boleh mengunci dirinya sendiri.
    if p_id = public.request_device() or exists (
      select 1 from public.devices d join public.admins a on a.username = d.username
      where d.id = p_id and a.role = 'developer'
    ) then
      raise exception 'own_device';
    end if;
  end if;
  update public.devices set
    blocked_at = case when p_reason is not null then now() end,
    reason = btrim(p_reason)
  where id = p_id;
  if not found then raise exception 'not_found'; end if;
end $$;

create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 1 and 120),
  description text not null default '' check (char_length(description) <= 4000),
  author text not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null
);
alter table public.announcements enable row level security;
revoke all on public.announcements from anon, authenticated;
grant select on public.announcements to anon, authenticated;
grant delete on public.announcements to authenticated;

-- Pengumuman yang sudah berakhir tidak terlihat oleh siapa pun.
create policy "active announcements are public" on public.announcements for select to anon, authenticated
  using (expires_at > now() and not (select public.device_blocked()));
create policy "admins delete announcements" on public.announcements for delete to authenticated
  using ((select public.is_admin()));

-- Waktu berakhir dihitung server agar tidak bergantung pada jam HP.
create function public.post_announcement(p_title text, p_description text, p_hours int) returns void
language plpgsql security definer set search_path = '' as $$
declare v_username text;
begin
  select username into v_username from public.admins where user_id = (select auth.uid());
  if not found then raise exception 'forbidden'; end if;
  if p_hours is null or p_hours not between 1 and 8760 then raise exception 'invalid_duration'; end if;
  delete from public.announcements where expires_at <= now();
  insert into public.announcements (title, description, author, expires_at)
  values (btrim(p_title), btrim(coalesce(p_description, '')), v_username, now() + make_interval(hours => p_hours));
end $$;

revoke execute on function public.request_device(), public.device_blocked(), public.check_in(text, text, text),
  public.list_devices(), public.set_device_block(text, text), public.post_announcement(text, text, int)
  from public, anon, authenticated;
grant execute on function public.request_device(), public.device_blocked(), public.check_in(text, text, text)
  to anon, authenticated;
grant execute on function public.list_devices(), public.set_device_block(text, text),
  public.post_announcement(text, text, int) to authenticated;
