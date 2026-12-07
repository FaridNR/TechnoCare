-- Hardening Storage upload bucket report-photos (Poin 10):
-- 1. Hanya akun terdaftar dengan profil TechnoCare yang dapat mengunggah foto.
-- 2. Validasi format path objek ketat (UUID folder sendiri, tanpa path traversal).
-- 3. Kuota upload per pengguna (mahasiswa maks 100 objek, staf maks 2000 objek) untuk mencegah storage exhaustion.

create or replace function private.can_upload_report_photo()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_role text := private.app_role();
  v_limit integer;
  v_count integer;
begin
  if v_role = 'mahasiswa' then
    v_limit := 100;
  elsif v_role in ('admin', 'teknisi') then
    v_limit := 2000;
  else
    return false;
  end if;

  select count(*) into v_count
  from storage.objects
  where bucket_id = 'report-photos'
    and (storage.foldername(name))[1] = auth.uid()::text;

  return v_count < v_limit;
end;
$$;

revoke execute on function private.can_upload_report_photo() from public, anon;
grant execute on function private.can_upload_report_photo() to authenticated;

drop policy if exists "upload foto ke folder sendiri" on storage.objects;
create policy "upload foto ke folder sendiri" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'report-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and name !~ '\.\.'
    and name ~ '^[0-9a-f-]{36}/[A-Za-z0-9._-]+$'
    and private.can_upload_report_photo()
  );

