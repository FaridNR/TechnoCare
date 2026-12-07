-- Mengizinkan mahasiswa memperbarui nomor telepon dan program studi miliknya sendiri,
-- sambil mengunci kolom identitas (role, username, nim, email, name) di level trigger database.

drop policy if exists "mahasiswa mengubah profil sendiri" on public.profiles;
create policy "mahasiswa mengubah profil sendiri" on public.profiles
  for update to authenticated
  using (public.app_role() = 'mahasiswa' and id = auth.uid())
  with check (public.app_role() = 'mahasiswa' and id = auth.uid());

create or replace function public.guard_profile_update()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_student_editable text[] := array['phone', 'prodi'];
  v_admin_tech_editable text[] := array['name', 'prodi'];
begin
  if current_user <> 'authenticated' then
    return new;
  end if;

  if public.app_role() = 'admin' then
    if old.role <> 'teknisi' or new.role <> 'teknisi' then
      raise exception 'Admin hanya boleh mengubah profil teknisi'
        using errcode = '42501';
    end if;
    if (to_jsonb(new) - v_admin_tech_editable) <> (to_jsonb(old) - v_admin_tech_editable) then
      raise exception 'Kolom profil teknisi ini tidak boleh diubah'
        using errcode = '42501';
    end if;
    return new;
  end if;

  if public.app_role() = 'mahasiswa' and old.id = auth.uid() then
    if (to_jsonb(new) - v_student_editable) <> (to_jsonb(old) - v_student_editable) then
      raise exception 'Mahasiswa hanya dapat mengubah nomor telepon dan program studi'
        using errcode = '42501';
    end if;
    if new.phone is null or length(regexp_replace(new.phone, '[^0-9]', '', 'g')) < 9 then
      raise exception 'Nomor telepon minimal 9 digit'
        using errcode = '22023';
    end if;
    if new.prodi is null or trim(new.prodi) = '' then
      raise exception 'Program studi wajib diisi'
        using errcode = '22023';
    end if;
    return new;
  end if;

  raise exception 'Tidak memiliki izin untuk mengubah profil ini'
    using errcode = '42501';
end;
$$;

revoke execute on function public.guard_profile_update() from public, anon, authenticated;

drop trigger if exists profiles_guard_update on public.profiles;
create trigger profiles_guard_update
before update on public.profiles
for each row execute function public.guard_profile_update();

