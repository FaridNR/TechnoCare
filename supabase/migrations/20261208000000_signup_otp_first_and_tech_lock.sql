-- Alur Sign Up 3 Tahap (Email -> OTP -> Lengkapi Data Diri & Password) + Kunci Nama Teknisi:
-- 1. handle_new_user() tetap mengunci domain @students.universitasmulia.ac.id, namun mengizinkan
--    pembuatan auth.users tanpa metadata profil saat jalur Email OTP (signInWithOtp).
-- 2. RPC complete_student_profile() membuat baris public.profiles dengan role='mahasiswa' hanya
--    setelah email kampus terverifikasi OTP (email_confirmed_at IS NOT NULL).
-- 3. guard_report_update() mengunci assigned_technician bagi teknisi begitu nama pelaksana sudah terisi.

-- ---------------------------------------------------------------------------
-- 1. Perbarui trigger handle_new_user() untuk mendukung pendaftaran Email OTP
-- ---------------------------------------------------------------------------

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
  if coalesce(new.raw_app_meta_data->>'managed_by', '') = 'admin' then
    return new;
  end if;

  if new.invited_at is not null then
    return new;
  end if;

  if v_email !~ '^[a-z0-9._%+-]+@students\.universitasmulia\.ac\.id$'
     or char_length(v_email) > 150 then
    raise exception 'Pendaftaran hanya diizinkan menggunakan email kampus @students.universitasmulia.ac.id'
      using errcode = '22023';
  end if;

  -- Jalur Sign Up 3 Tahap (signInWithOtp): akun Auth dibuat lebih dulu tanpa metadata profil.
  -- Selama baris public.profiles belum dibuat lewat complete_student_profile(), RLS memblokir seluruh tabel.
  if v_name = '' and v_nim = '' and v_prodi = '' and v_phone = '' then
    return new;
  end if;

  if v_name = '' or v_nim = '' or v_prodi = '' or v_phone = '' then
    raise exception 'Nama, NIM, Prodi, dan Nomor Telepon wajib diisi.'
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
  values (new.id, v_nim, 'mahasiswa', v_name, v_nim, v_prodi, v_email, v_phone)
  on conflict (id) do nothing;

  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. RPC complete_student_profile(): melengkapi profil setelah email terverifikasi OTP
-- ---------------------------------------------------------------------------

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

  select lower(trim(coalesce(email, ''))), email_confirmed_at
  into v_email, v_confirmed_at
  from auth.users
  where id = v_uid;

  if not found or v_confirmed_at is null then
    raise exception 'Email kampus belum diverifikasi melalui OTP.'
      using errcode = '42501';
  end if;

  if v_email !~ '^[a-z0-9._%+-]+@students\.universitasmulia\.ac\.id$'
     or char_length(v_email) > 150 then
    raise exception 'Pendaftaran hanya diizinkan menggunakan email kampus @students.universitasmulia.ac.id'
      using errcode = '22023';
  end if;

  if exists (select 1 from public.profiles where id = v_uid) then
    raise exception 'Profil akun ini sudah terdaftar. Silakan masuk lewat halaman Login.'
      using errcode = '23505';
  end if;

  if v_name = '' or v_nim = '' or v_prodi = '' or v_phone = '' then
    raise exception 'Nama, NIM, Program Studi, dan Nomor Telepon wajib diisi.'
      using errcode = '22023';
  end if;

  if char_length(v_name) > 100 or char_length(v_prodi) > 100 or char_length(v_phone) > 25 then
    raise exception 'Panjang data diri melebihi batas yang diizinkan.'
      using errcode = '22023';
  end if;

  if v_nim !~ '^[0-9]{4,20}$' then
    raise exception 'Format NIM tidak valid (4-20 digit angka).'
      using errcode = '22023';
  end if;

  if length(regexp_replace(v_phone, '[^0-9]', '', 'g')) < 9 then
    raise exception 'Nomor telepon minimal 9 digit.'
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

-- ---------------------------------------------------------------------------
-- 3. Kunci nama teknisi (assigned_technician) pada guard_report_update()
-- ---------------------------------------------------------------------------

create or replace function public.guard_report_update()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_role text;
  v_student_editable text[] := array['status', 'is_student_confirmed', 'resolved_at', 'rating', 'rating_comment', 'updated_at'];
  v_tech_editable text[] := array['status', 'assigned_technician', 'proof_photos', 'is_student_confirmed', 'resolved_at', 'updated_at'];
  v_admin_editable text[] := array['status', 'proof_photos', 'is_student_confirmed', 'resolved_at', 'updated_at', 'building', 'category_name', 'reporter_name'];
begin
  if current_user <> 'authenticated' then
    return new;
  end if;

  v_role := private.app_role();

  if v_role = 'mahasiswa' then
    if old.reporter_id is distinct from auth.uid() then
      raise exception 'Mahasiswa hanya dapat mengubah laporannya sendiri'
        using errcode = '42501';
    end if;

    if (to_jsonb(new) - v_student_editable) <> (to_jsonb(old) - v_student_editable) then
      raise exception 'Kolom laporan ini hanya bisa diubah petugas sarpras'
        using errcode = '42501';
    end if;

    if old.is_student_confirmed then
      if new.status <> old.status
         or new.is_student_confirmed <> true
         or new.resolved_at is distinct from old.resolved_at then
        raise exception 'Laporan yang sudah dikonfirmasi selesai tidak dapat diubah statusnya'
          using errcode = '42501';
      end if;
      return new;
    end if;

    if old.status = 'dilaporkan' then
      if new.status <> 'ditolak'
         or new.is_student_confirmed <> false
         or new.rating is not null
         or new.rating_comment is not null
         or new.resolved_at is not null then
        raise exception 'Pelapor hanya dapat membatalkan laporan yang masih menunggu verifikasi'
          using errcode = '42501';
      end if;
      return new;
    end if;

    if old.status = 'selesai' then
      if new.status = 'diproses' then
        if new.is_student_confirmed <> false or new.resolved_at is not null then
          raise exception 'Status reopen tidak valid'
            using errcode = '42501';
        end if;
        return new;
      end if;

      if new.status = 'selesai' then
        if new.is_student_confirmed = true
           and (new.rating is null or length(trim(coalesce(new.rating_comment, ''))) = 0) then
          raise exception 'Konfirmasi selesai memerlukan rating dan ulasan'
            using errcode = '22023';
        end if;
        return new;
      end if;

      raise exception 'Perubahan status % ke % tidak diizinkan untuk pelapor', old.status, new.status
        using errcode = '42501';
    end if;

    raise exception 'Laporan pada tahap % tidak dapat diubah oleh pelapor', old.status
      using errcode = '42501';
  end if;

  if v_role = 'teknisi' then
    if (to_jsonb(new) - v_tech_editable) <> (to_jsonb(old) - v_tech_editable) then
      raise exception 'Teknisi hanya boleh mengubah progres penanganan laporan'
        using errcode = '42501';
    end if;

    -- Kunci nama teknisi pelaksana begitu sudah diisi pada tahap Ambil Tugas.
    if old.assigned_technician is not null
       and trim(old.assigned_technician) <> ''
       and new.assigned_technician is distinct from old.assigned_technician then
      raise exception 'Nama teknisi yang mengerjakan sudah terkunci dan tidak dapat diubah'
        using errcode = '42501';
    end if;

    if old.is_student_confirmed or new.is_student_confirmed = true then
      raise exception 'Teknisi tidak dapat mengubah konfirmasi akhir mahasiswa'
        using errcode = '42501';
    end if;

    if not (
      (old.status = 'diproses' and new.status in ('diproses', 'diperbaiki'))
      or (old.status = 'diperbaiki' and new.status = 'selesai')
    ) then
      raise exception 'Perubahan status % ke % tidak diizinkan untuk teknisi', old.status, new.status
        using errcode = '42501';
    end if;

    return new;
  end if;

  if v_role = 'admin' then
    if (to_jsonb(new) - v_admin_editable) <> (to_jsonb(old) - v_admin_editable) then
      raise exception 'Kolom laporan ini tidak boleh diubah admin'
        using errcode = '42501';
    end if;

    if new.is_student_confirmed is distinct from old.is_student_confirmed
       and new.is_student_confirmed = true then
      raise exception 'Konfirmasi akhir hanya dapat dilakukan mahasiswa pelapor'
        using errcode = '42501';
    end if;

    if new.status <> old.status
       and not (old.status = 'dilaporkan' and new.status in ('diproses', 'ditolak')) then
      raise exception 'Admin hanya dapat meneruskan atau menolak laporan berstatus dilaporkan'
        using errcode = '42501';
    end if;

    return new;
  end if;

  raise exception 'Tidak memiliki izin untuk mengubah laporan'
    using errcode = '42501';
end;
$$;

revoke execute on function public.guard_report_update() from public, anon, authenticated;

