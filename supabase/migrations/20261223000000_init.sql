create table public.scripts (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 1 and 120),
  description text not null default '' check (char_length(description) <= 4000),
  category text not null check (category in ('monetloader', 'cleo', 'aml')),
  download_url text not null check (download_url ~* '^https?://[^[:space:]]+$' and char_length(download_url) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index scripts_created_at_idx on public.scripts (created_at desc);

create table public.admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9_.]{3,32}$')
);

alter table public.scripts enable row level security;
alter table public.admins enable row level security;

create function public.is_admin() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.admins where user_id = (select auth.uid())) $$;

create function public.touch_updated_at() returns trigger
language plpgsql set search_path = ''
as $$ begin new.updated_at = now(); return new; end $$;

create trigger scripts_touch_updated_at before update on public.scripts
for each row execute function public.touch_updated_at();

create policy "scripts are public" on public.scripts for select to anon, authenticated using (true);
create policy "admins insert scripts" on public.scripts for insert to authenticated with check ((select public.is_admin()));
create policy "admins update scripts" on public.scripts for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "admins delete scripts" on public.scripts for delete to authenticated using ((select public.is_admin()));

revoke all on public.scripts, public.admins from anon, authenticated;
grant select on public.scripts to anon, authenticated;
grant insert, update, delete on public.scripts to authenticated;
revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;
