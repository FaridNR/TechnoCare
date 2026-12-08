-- Menutup celah pre-verification profile/NIM squatting pada handle_new_user():
-- Pendaftaran publik hanya memvalidasi domain email kampus pada auth.users.
-- Pembuatan baris public.profiles wajib melewati complete_student_profile() setelah
-- email terverifikasi OTP (email_confirmed_at IS NOT NULL).

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(trim(coalesce(new.email, '')));
begin
  if coalesce(new.raw_app_meta_data->>'managed_by', '') = 'admin' then
    return new;
  end if;

  if new.invited_at is not null then
    return new;
  end if;

  if v_email !~ '^[a-z0-9._+-]+@students\.universitasmulia\.ac\.id$'
     or char_length(v_email) > 150 then
    raise exception 'Pendaftaran hanya diizinkan menggunakan email kampus @students.universitasmulia.ac.id'
      using errcode = '22023';
  end if;

  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

-- Selaraskan regex email kampus di complete_student_profile() (tanpa karakter wildcard '%').
create or replace function public.complete_student_profile(
  p_name text,
  p_nim text,
  p_prodi text,
  p_phone text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_email text;
  v_confirmed_at timestamptz;
  v_name text := trim(coalesce(p_name, ''));
  v_nim text := trim(coalesce(p_nim, ''));
  v_prodi text := trim(coalesce(p_prodi, ''));
  v_phone text := trim(coalesce(p_phone, ''));
begin
  if v_uid is null then
    raise exception 'Sesi verifikasi tidak ditemukan. Silakan verifikasi ulang email kampusmu.'
      using errcode = '42501';
  end if;

  select lower(trim(coalesce(u.email, ''))), u.email_confirmed_at
    into v_email, v_confirmed_at
  from auth.users u
  where u.id = v_uid;

  if v_confirmed_at is null then
    raise exception 'Email kampus belum diverifikasi melalui kode OTP.'
      using errcode = '42501';
  end if;

  if v_email !~ '^[a-z0-9._+-]+@students\.universitasmulia\.ac\.id$'
     or char_length(v_email) > 150 then
    raise exception 'Pendaftaran hanya diizinkan menggunakan email kampus @students.universitasmulia.ac.id'
      using errcode = '22023';
  end if;

  if exists (select 1 from public.profiles where id = v_uid) then
    raise exception 'Profil mahasiswa sudah terdaftar.'
      using errcode = '23505';
  end if;

  if v_name = '' or v_nim = '' or v_prodi = '' or v_phone = '' then
    raise exception 'Nama, NIM, Program Studi, dan Nomor Telepon wajib diisi.'
      using errcode = '22023';
  end if;

  if char_length(v_name) > 100 or char_length(v_prodi) > 100 or char_length(v_phone) > 25 then
    raise exception 'Panjang data pendaftaran melebihi batas yang diizinkan.'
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
  values (v_uid, v_nim, 'mahasiswa', v_name, v_nim, v_prodi, v_email, v_phone);
end;
$$;

revoke execute on function public.complete_student_profile(text, text, text, text) from public, anon;
grant execute on function public.complete_student_profile(text, text, text, text) to authenticated;

