-- Membuat akun admin baru. Ganti username dan password, lalu jalankan di Supabase SQL Editor.
do $$
declare
  v_username text := 'ganti_username';
  v_password text := 'ganti_password_minimal_8';
  v_id uuid := gen_random_uuid();
  v_email text;
begin
  if v_password = 'ganti_password_minimal_8' or char_length(v_password) < 8 then
    raise exception 'Ganti password (minimal 8 karakter)';
  end if;
  v_email := v_username || '@admin.samphub.app';

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change, email_change_token_new
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
    extensions.crypt(v_password, extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', ''
  );

  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), v_id, v_id::text,
    jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
    'email', now(), now(), now());

  insert into public.admins (user_id, username) values (v_id, v_username);
end $$;
