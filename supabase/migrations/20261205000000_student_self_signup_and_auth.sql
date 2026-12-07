-- Pembaruan sistem autentikasi TechnoCare:
-- 1. Kolom email & phone pada profiles untuk registrasi mandiri mahasiswa.
-- 2. Trigger handle_new_user mengunci pendaftaran publik hanya untuk domain
--    @students.universitasmulia.ac.id dengan role wajib 'mahasiswa'.
-- 3. RLS profiles dikunci agar admin hanya dapat mengubah data teknisi (mahasiswa read-only).

alter table public.profiles
  add column if not exists email text,
  add column if not exists phone text;

create unique index if not exists profiles_email_lower_idx
  on public.profiles (lower(email))
  where email is not null;

-- Admin hanya boleh mengubah profil teknisi, tidak boleh mengubah mahasiswa atau admin lain.
drop policy if exists "admin mengubah profil" on public.profiles;
create policy "admin mengubah profil teknisi" on public.profiles
  for update to authenticated
  using (public.app_role() = 'admin' and role = 'teknisi')
  with check (public.app_role() = 'admin' and role = 'teknisi');

-- Trigger pembuatan profil otomatis saat mahasiswa mendaftar mandiri via Supabase Auth.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(trim(coalesce(new.email, '')));
  v_name text := trim(coalesce(new.raw_user_meta_data->>'name', ''));
  v_nim text := trim(coalesce(new.raw_user_meta_data->>'nim', ''));
  v_prodi text := trim(coalesce(new.raw_user_meta_data->>'prodi', ''));
  v_phone text := trim(coalesce(new.raw_user_meta_data->>'phone', ''));
begin
  -- Akun internal yang dibuat oleh Edge Function admin-users atau seed dilewati.
  if coalesce(new.raw_app_meta_data->>'managed_by', '') = 'admin' then
    return new;
  end if;

  -- Undangan langsung dari Supabase Dashboard dilewati agar pengujian invite tetap bekerja.
  if new.invited_at is not null then
    return new;
  end if;

  -- Pendaftaran publik wajib menggunakan email resmi mahasiswa Universitas Mulia.
  if v_email = '' or v_email not like '%@students.universitasmulia.ac.id' then
    raise exception 'Pendaftaran hanya diizinkan menggunakan email kampus @students.universitasmulia.ac.id'
      using errcode = '22023';
  end if;

  if v_name = '' or v_nim = '' or v_prodi = '' or v_phone = '' then
    raise exception 'Nama, NIM, Prodi, dan Nomor Telepon wajib diisi.'
      using errcode = '22023';
  end if;

  if v_nim !~ '^[0-9]{4,20}$' then
    raise exception 'Format NIM tidak valid.'
      using errcode = '22023';
  end if;

  if length(regexp_replace(v_phone, '[^0-9]', '', 'g')) < 9 then
    raise exception 'Nomor telepon tidak valid.'
      using errcode = '22023';
  end if;

  if exists (
    select 1 from public.profiles
    where lower(username) = lower(v_nim) or lower(coalesce(nim, '')) = lower(v_nim)
  ) then
    raise exception 'NIM sudah terdaftar di TechnoCare.'
      using errcode = '23505';
  end if;

  insert into public.profiles (id, username, role, name, nim, prodi, email, phone)
  values (new.id, v_nim, 'mahasiswa', v_name, v_nim, v_prodi, v_email, v_phone)
  on conflict (id) do nothing;

  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

