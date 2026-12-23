-- File script yang diunggah admin. Siapa pun boleh mengunduh lewat URL publik.
insert into storage.buckets (id, name, public, file_size_limit)
values ('scripts', 'scripts', true, 52428800);

create policy "admins read script files" on storage.objects for select to authenticated
  using (bucket_id = 'scripts' and (select public.is_admin()));
create policy "admins upload script files" on storage.objects for insert to authenticated
  with check (bucket_id = 'scripts' and (select public.is_admin()));
create policy "admins delete script files" on storage.objects for delete to authenticated
  using (bucket_id = 'scripts' and (select public.is_admin()));
