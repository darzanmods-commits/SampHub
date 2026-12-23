-- Peran developer dan admin. Developer mengelola akun admin.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

alter table public.admins
  add column role text not null default 'admin' check (role in ('developer', 'admin')),
  add column secret_id uuid,
  add column created_at timestamptz not null default now();

-- Username boleh memakai huruf besar, tetapi unik tanpa membedakannya.
alter table public.admins drop constraint admins_username_check, drop constraint admins_username_key;
alter table public.admins add constraint admins_username_check
  check (char_length(username) between 3 and 32 and username ~ '^[A-Za-z0-9]+([._][A-Za-z0-9]+)*$');
create unique index admins_username_lower_idx on public.admins (lower(username));

create function public.is_developer() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.admins where user_id = (select auth.uid()) and role = 'developer') $$;

create function private.check_credentials(p_username text, p_password text) returns void
language plpgsql set search_path = '' as $$
begin
  if p_username is null or char_length(p_username) not between 3 and 32
     or p_username !~ '^[A-Za-z0-9]+([._][A-Za-z0-9]+)*$' then
    raise exception 'invalid_username';
  end if;
  if p_password is not null and (char_length(p_password) < 6 or octet_length(p_password) > 72) then
    raise exception 'invalid_password';
  end if;
end $$;

-- Password admin disimpan terenkripsi di Vault. Password developer tidak disimpan.
create function private.create_account(p_username text, p_password text, p_role text) returns uuid
language plpgsql set search_path = '' as $$
declare
  v_id uuid := gen_random_uuid();
  v_email text := lower(p_username) || '@admin.samphub.app';
begin
  if p_password is null then raise exception 'invalid_password'; end if;
  perform private.check_credentials(p_username, p_password);
  if exists (select 1 from public.admins where lower(username) = lower(p_username))
     or exists (select 1 from auth.users where email = v_email) then
    raise exception 'username_taken';
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change, email_change_token_new
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
    extensions.crypt(p_password, extensions.gen_salt('bf', 10)), now(),
    '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', ''
  );
  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), v_id, v_id::text,
    jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
    'email', now(), now(), now());
  insert into public.admins (user_id, username, role, secret_id)
  values (v_id, p_username, p_role,
    case when p_role = 'admin' then vault.create_secret(p_password) end);
  return v_id;
end $$;

create function public.my_account() returns table (username text, role text)
language sql stable security definer set search_path = ''
as $$ select a.username, a.role from public.admins a where a.user_id = (select auth.uid()) $$;

create function public.change_my_account(p_current text, p_username text, p_password text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_account public.admins;
  v_email text := lower(p_username) || '@admin.samphub.app';
begin
  select * into v_account from public.admins where user_id = v_uid;
  if not found then raise exception 'forbidden'; end if;
  if not exists (select 1 from auth.users u where u.id = v_uid
                 and u.encrypted_password = extensions.crypt(p_current, u.encrypted_password)) then
    raise exception 'wrong_password';
  end if;
  perform private.check_credentials(p_username, p_password);
  if exists (select 1 from public.admins where lower(username) = lower(p_username) and user_id <> v_uid)
     or exists (select 1 from auth.users where email = v_email and id <> v_uid) then
    raise exception 'username_taken';
  end if;

  update auth.users set
    email = v_email,
    encrypted_password = case when p_password is null then encrypted_password
                              else extensions.crypt(p_password, extensions.gen_salt('bf', 10)) end,
    updated_at = now()
  where id = v_uid;
  update auth.identities set identity_data = identity_data || jsonb_build_object('email', v_email), updated_at = now()
  where user_id = v_uid and provider = 'email';
  update public.admins set username = p_username where user_id = v_uid;

  if v_account.role = 'admin' then
    if v_account.secret_id is null then
      update public.admins set secret_id = vault.create_secret(coalesce(p_password, p_current)) where user_id = v_uid;
    else
      perform vault.update_secret(v_account.secret_id, coalesce(p_password, p_current));
    end if;
  end if;

  -- Ganti password mengakhiri sesi di perangkat lain.
  if p_password is not null then
    delete from auth.sessions where user_id = v_uid and id::text is distinct from (auth.jwt() ->> 'session_id');
  end if;
end $$;

-- password bernilai null jika diubah di luar aplikasi (tidak cocok lagi dengan hash).
create function public.list_admins() returns table (id uuid, username text, password text, created_at timestamptz)
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_developer() then raise exception 'forbidden'; end if;
  return query
    select a.user_id, a.username,
      case when u.encrypted_password = extensions.crypt(s.decrypted_secret, u.encrypted_password)
           then s.decrypted_secret end,
      a.created_at
    from public.admins a
    join auth.users u on u.id = a.user_id
    left join vault.decrypted_secrets s on s.id = a.secret_id
    where a.role = 'admin'
    order by a.created_at desc;
end $$;

create function public.create_admin(p_username text, p_password text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_developer() then raise exception 'forbidden'; end if;
  perform private.create_account(p_username, p_password, 'admin');
end $$;

create function public.delete_admin(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_secret uuid;
begin
  if not public.is_developer() then raise exception 'forbidden'; end if;
  select secret_id into v_secret from public.admins where user_id = p_id and role = 'admin';
  if not found then raise exception 'not_found'; end if;
  delete from vault.secrets where id = v_secret;
  delete from auth.users where id = p_id;
end $$;

revoke execute on function public.is_developer(), public.my_account(),
  public.change_my_account(text, text, text), public.list_admins(),
  public.create_admin(text, text), public.delete_admin(uuid) from public, anon;
grant execute on function public.is_developer(), public.my_account(),
  public.change_my_account(text, text, text), public.list_admins(),
  public.create_admin(text, text), public.delete_admin(uuid) to authenticated;
