-- Hardening keamanan TechnoCare (Poin 6, 7, dan 8):
-- 6. Memindahkan pembuatan notifikasi ke trigger database & support_report(), lalu mencabut
--    hak INSERT langsung pada public.notifications dari client (anti notification bombing).
-- 7. Menambahkan CHECK batas panjang kolom, allowlist URL foto Storage Supabase resmi,
--    batas entri timeline per laporan oleh mahasiswa, dan regex ketat email kampus.
-- 8. Memindahkan fungsi helper RLS (app_role, is_staff, my_scope) ke schema privat non-exposed
--    serta mencabut hak EXECUTE anon/authenticated pada public.rls_auto_enable() dan fungsi trigger.

-- ---------------------------------------------------------------------------
-- Poin 8a: Schema privat untuk fungsi helper internal (tidak terekspos RPC)
-- ---------------------------------------------------------------------------

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.app_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function private.is_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(private.app_role() in ('admin', 'teknisi'), false)
$$;

create or replace function private.my_scope()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case p.role
    when 'admin' then 'admin'
    when 'teknisi' then 'teknisi'
    else 'nim:' || coalesce(p.nim, p.username)
  end
  from public.profiles p
  where p.id = auth.uid()
$$;

revoke execute on function private.app_role() from public, anon;
grant execute on function private.app_role() to authenticated;

revoke execute on function private.is_staff() from public, anon;
grant execute on function private.is_staff() to authenticated;

revoke execute on function private.my_scope() from public, anon;
grant execute on function private.my_scope() to authenticated;

-- ---------------------------------------------------------------------------
-- Poin 7a: Helper validasi URL foto (hanya Storage resmi project TechnoCare)
-- Catatan: sesuaikan project ref jika di-deploy ke project Supabase lain.
-- ---------------------------------------------------------------------------

create or replace function private.is_valid_report_photo_url(p_url text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_url is not null
    and char_length(p_url) <= 500
    and p_url !~ '\.\.'
    and p_url ~ '^https://ttwdiunithezpjlipake\.supabase\.co/storage/v1/object/public/report-photos/[0-9a-f-]{36}/[A-Za-z0-9._-]+$'
$$;

create or replace function private.all_valid_report_photo_urls(p_urls text[], p_max integer)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_urls is not null
    and coalesce(array_length(p_urls, 1), 0) <= p_max
    and not exists (
      select 1
      from unnest(p_urls) as u
      where not private.is_valid_report_photo_url(u)
    )
$$;

revoke execute on function private.is_valid_report_photo_url(text) from public, anon;
grant execute on function private.is_valid_report_photo_url(text) to authenticated;

revoke execute on function private.all_valid_report_photo_urls(text[], integer) from public, anon;
grant execute on function private.all_valid_report_photo_urls(text[], integer) to authenticated;

-- ---------------------------------------------------------------------------
-- Poin 8b: Migrasikan seluruh RLS policy ke private.* lalu hapus helper public.*
-- ---------------------------------------------------------------------------

drop policy if exists "profil terbaca oleh petugas atau pemilik sendiri" on public.profiles;
create policy "profil terbaca oleh petugas atau pemilik sendiri" on public.profiles
  for select to authenticated
  using (private.is_staff() or id = auth.uid());

drop policy if exists "admin mengubah profil teknisi" on public.profiles;
create policy "admin mengubah profil teknisi" on public.profiles
  for update to authenticated
  using (private.app_role() = 'admin' and role = 'teknisi')
  with check (private.app_role() = 'admin' and role = 'teknisi');

drop policy if exists "mahasiswa mengubah profil sendiri" on public.profiles;
create policy "mahasiswa mengubah profil sendiri" on public.profiles
  for update to authenticated
  using (private.app_role() = 'mahasiswa' and id = auth.uid())
  with check (private.app_role() = 'mahasiswa' and id = auth.uid());

drop policy if exists "gedung terbaca oleh akun terdaftar" on public.buildings;
create policy "gedung terbaca oleh akun terdaftar" on public.buildings
  for select to authenticated
  using (private.app_role() is not null);

drop policy if exists "admin mengelola gedung" on public.buildings;
create policy "admin mengelola gedung" on public.buildings
  for all to authenticated
  using (private.app_role() = 'admin')
  with check (private.app_role() = 'admin');

drop policy if exists "kategori terbaca oleh akun terdaftar" on public.categories;
create policy "kategori terbaca oleh akun terdaftar" on public.categories
  for select to authenticated
  using (private.app_role() is not null);

drop policy if exists "admin mengelola kategori" on public.categories;
create policy "admin mengelola kategori" on public.categories
  for all to authenticated
  using (private.app_role() = 'admin')
  with check (private.app_role() = 'admin');

drop policy if exists "laporan terbaca oleh petugas, pelapor, atau transparansi aktif" on public.reports;
create policy "laporan terbaca oleh petugas, pelapor, atau transparansi aktif" on public.reports
  for select to authenticated
  using (
    private.is_staff()
    or reporter_id = auth.uid()
    or (
      private.app_role() = 'mahasiswa'
      and status in ('dilaporkan', 'diproses', 'diperbaiki', 'selesai')
    )
  );

drop policy if exists "petugas atau pelapor mengubah laporan" on public.reports;
create policy "petugas atau pelapor mengubah laporan" on public.reports
  for update to authenticated
  using (private.is_staff() or reporter_id = auth.uid())
  with check (private.is_staff() or reporter_id = auth.uid());

drop policy if exists "linimasa terbaca sesuai akses laporan" on public.report_timeline;
create policy "linimasa terbaca sesuai akses laporan" on public.report_timeline
  for select to authenticated
  using (
    private.is_staff()
    or exists (
      select 1 from public.reports r
      where r.id = report_timeline.report_id
        and (
          r.reporter_id = auth.uid()
          or (
            private.app_role() = 'mahasiswa'
            and r.status in ('dilaporkan', 'diproses', 'diperbaiki', 'selesai')
          )
        )
    )
  );

drop policy if exists "petugas atau pelapor menambah linimasa" on public.report_timeline;
create policy "petugas atau pelapor menambah linimasa" on public.report_timeline
  for insert to authenticated
  with check (
    private.is_staff()
    or exists (
      select 1 from public.reports r
      where r.id = report_id and r.reporter_id = auth.uid()
    )
  );

drop policy if exists "notifikasi milik penerima" on public.notifications;
create policy "notifikasi milik penerima" on public.notifications
  for select to authenticated
  using (recipient_scope in (private.my_scope(), 'all'));

drop policy if exists "penerima menandai notifikasi" on public.notifications;
create policy "penerima menandai notifikasi" on public.notifications
  for update to authenticated
  using (recipient_scope in (private.my_scope(), 'all'))
  with check (recipient_scope in (private.my_scope(), 'all'));

-- Poin 6: Cabut hak INSERT langsung client pada public.notifications (dibuat server via trigger).
drop policy if exists "akun terdaftar mengirim notifikasi" on public.notifications;
revoke insert on public.notifications from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Poin 7b: Perketat handle_new_user(), guard_profile_update(), guard_report_update(),
--          dan guard_report_timeline_insert() agar memakai private.* + batas input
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

  if private.app_role() = 'admin' then
    if old.role <> 'teknisi' or new.role <> 'teknisi' then
      raise exception 'Admin hanya boleh mengubah profil teknisi'
        using errcode = '42501';
    end if;
    if (to_jsonb(new) - v_admin_tech_editable) <> (to_jsonb(old) - v_admin_tech_editable) then
      raise exception 'Kolom profil teknisi ini tidak boleh diubah'
        using errcode = '42501';
    end if;
    if trim(coalesce(new.name, '')) = '' or char_length(trim(new.name)) > 100 then
      raise exception 'Nama teknisi tidak valid'
        using errcode = '22023';
    end if;
    if new.prodi is not null and char_length(trim(new.prodi)) > 100 then
      raise exception 'Bidang keahlian maksimal 100 karakter'
        using errcode = '22023';
    end if;
    return new;
  end if;

  if private.app_role() = 'mahasiswa' and old.id = auth.uid() then
    if (to_jsonb(new) - v_student_editable) <> (to_jsonb(old) - v_student_editable) then
      raise exception 'Mahasiswa hanya dapat mengubah nomor telepon dan program studi'
        using errcode = '42501';
    end if;
    if new.phone is null
       or length(regexp_replace(new.phone, '[^0-9]', '', 'g')) < 9
       or char_length(trim(new.phone)) > 25 then
      raise exception 'Nomor telepon tidak valid (9-25 karakter)'
        using errcode = '22023';
    end if;
    if new.prodi is null or trim(new.prodi) = '' or char_length(trim(new.prodi)) > 100 then
      raise exception 'Program studi wajib diisi (maksimal 100 karakter)'
        using errcode = '22023';
    end if;
    return new;
  end if;

  raise exception 'Tidak memiliki izin untuk mengubah profil ini'
    using errcode = '42501';
end;
$$;

revoke execute on function public.guard_profile_update() from public, anon, authenticated;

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

create or replace function public.guard_report_timeline_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile record;
  v_report record;
  v_student_entries integer;
begin
  if current_user <> 'authenticated' then
    return new;
  end if;

  select role, name, nim, username into v_profile
  from public.profiles
  where id = auth.uid();

  if not found then
    raise exception 'Profil pengguna tidak ditemukan'
      using errcode = '42501';
  end if;

  select reporter_id, status into v_report
  from public.reports
  where id = new.report_id;

  if not found then
    raise exception 'Laporan tidak ditemukan'
      using errcode = '23503';
  end if;

  if v_profile.role = 'mahasiswa' then
    if v_report.reporter_id is distinct from auth.uid() then
      raise exception 'Hanya pelapor yang dapat menambahkan linimasa laporan ini'
        using errcode = '42501';
    end if;
    if new.status <> v_report.status
       or new.status not in ('dilaporkan', 'diproses', 'selesai', 'ditolak') then
      raise exception 'Status linimasa tidak sesuai status laporan saat ini'
        using errcode = '42501';
    end if;

    -- Batasi jumlah entri timeline mahasiswa per laporan agar tidak bisa disalahgunakan untuk spam notifikasi.
    select count(*) into v_student_entries
    from public.report_timeline
    where report_id = new.report_id and role = 'Mahasiswa Pelapor';

    if v_student_entries >= 10 then
      raise exception 'Batas entri linimasa untuk laporan ini telah tercapai'
        using errcode = '42501';
    end if;

    new.role := 'Mahasiswa Pelapor';
    new.actor := case
      when new.status = 'dilaporkan' then
        format('%s (%s)', v_profile.name, coalesce(v_profile.nim, v_profile.username))
      else v_profile.name
    end;
    new.proof_photo_url := null;
    return new;
  end if;

  if v_profile.role = 'teknisi' then
    if new.status <> v_report.status
       or new.status not in ('diproses', 'diperbaiki', 'selesai') then
      raise exception 'Teknisi hanya boleh mencatat linimasa sesuai status pengerjaan'
        using errcode = '42501';
    end if;
    new.role := 'Teknisi Sarpras UM';
    new.actor := v_profile.name;
    return new;
  end if;

  if v_profile.role = 'admin' then
    if new.status <> v_report.status
       or new.status not in ('diproses', 'ditolak') then
      raise exception 'Admin hanya boleh mencatat linimasa penerusan atau penolakan'
        using errcode = '42501';
    end if;
    new.role := 'Unit Sarana & Prasarana UM';
    new.actor := v_profile.name;
    return new;
  end if;

  raise exception 'Peran tidak diizinkan menambahkan linimasa'
    using errcode = '42501';
end;
$$;

revoke execute on function public.guard_report_timeline_insert() from public, anon, authenticated;

-- Sekarang aman menghapus fungsi helper lama di schema public (tidak lagi direferensikan policy/trigger).
drop function if exists public.my_scope();
drop function if exists public.is_staff();
drop function if exists public.app_role();

-- Cabut EXECUTE dari public.rls_auto_enable() jika ada (peringatan Security Advisor 0028/0029).
do $$
begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    execute 'revoke execute on function public.rls_auto_enable() from public, anon, authenticated';
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Poin 7c: CHECK constraints panjang kolom & allowlist URL foto Storage
-- ---------------------------------------------------------------------------

alter table public.profiles
  drop constraint if exists profiles_lengths_chk,
  add constraint profiles_lengths_chk check (
    char_length(username) between 2 and 50
    and char_length(name) between 1 and 100
    and (nim is null or char_length(nim) <= 20)
    and (prodi is null or char_length(prodi) <= 100)
    and (email is null or char_length(email) <= 150)
    and (phone is null or char_length(phone) <= 25)
  );

alter table public.buildings
  drop constraint if exists buildings_name_len_chk,
  add constraint buildings_name_len_chk check (char_length(name) between 1 and 100);

alter table public.categories
  drop constraint if exists categories_lengths_chk,
  add constraint categories_lengths_chk check (
    char_length(id) between 1 and 64
    and char_length(name) between 1 and 100
    and char_length(icon) between 1 and 64
  );

alter table public.reports
  drop constraint if exists reports_lengths_chk,
  add constraint reports_lengths_chk check (
    char_length(id) between 1 and 80
    and char_length(reporter_name) between 1 and 100
    and char_length(reporter_nim) between 1 and 50
    and char_length(category_id) between 1 and 64
    and char_length(category_name) between 1 and 100
    and char_length(building) between 1 and 100
    and char_length(room) between 1 and 120
    and char_length(title) between 1 and 150
    and char_length(description) between 1 and 2000
    and (assigned_technician is null or char_length(assigned_technician) <= 100)
    and (rating_comment is null or char_length(rating_comment) <= 1000)
  );

alter table public.reports
  drop constraint if exists reports_photos_valid_chk,
  add constraint reports_photos_valid_chk check (
    private.all_valid_report_photo_urls(photos, 5)
    and private.all_valid_report_photo_urls(proof_photos, 10)
  );

alter table public.report_timeline
  drop constraint if exists report_timeline_lengths_and_photo_chk,
  add constraint report_timeline_lengths_and_photo_chk check (
    char_length(actor) between 1 and 150
    and char_length(role) between 1 and 60
    and char_length(note) between 1 and 1500
    and (proof_photo_url is null or private.is_valid_report_photo_url(proof_photo_url))
  );

alter table public.notifications
  drop constraint if exists notifications_lengths_chk,
  add constraint notifications_lengths_chk check (
    char_length(id) between 1 and 120
    and char_length(report_code) between 1 and 40
    and char_length(title) between 1 and 150
    and char_length(message) between 1 and 1000
    and char_length(recipient_scope) between 1 and 64
  );

-- ---------------------------------------------------------------------------
-- Poin 6b: Trigger server-side untuk pembuatan notifikasi secara otomatis
-- ---------------------------------------------------------------------------

create or replace function public.notify_on_report_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
  values (
    'notif_new_' || new.id,
    new.code,
    left('Laporan Baru ' || new.code, 150),
    left(format('%s melaporkan "%s" di %s - %s.', new.reporter_name, new.title, new.building, new.room), 1000),
    'admin',
    false
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

revoke execute on function public.notify_on_report_insert() from public, anon, authenticated;

drop trigger if exists reports_notify_insert on public.reports;
create trigger reports_notify_insert
after insert on public.reports
for each row execute function public.notify_on_report_insert();

create or replace function public.notify_on_timeline_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report record;
  v_status_label text;
  v_target_nim text;
  v_notif_prefix text := 'notif_tl_' || new.id::text;
begin
  select code, title, building, room, reporter_nim, supporter_nims, assigned_technician, is_student_confirmed
  into v_report
  from public.reports
  where id = new.report_id;

  if not found then
    return new;
  end if;

  v_status_label := case new.status
    when 'dilaporkan' then 'Dilaporkan'
    when 'diproses' then 'Diproses'
    when 'diperbaiki' then 'Diperbaiki'
    when 'selesai' then 'Selesai'
    when 'ditolak' then 'Ditolak'
    else new.status
  end;

  -- 1. Admin meneruskan atau menolak laporan
  if new.role = 'Unit Sarana & Prasarana UM' then
    for v_target_nim in
      select distinct u.nim
      from (
        select v_report.reporter_nim as nim
        union all
        select unnest(v_report.supporter_nims) as nim
      ) u
      where u.nim is not null and u.nim <> '' and u.nim <> 'deleted'
    loop
      insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
      values (
        v_notif_prefix || '_nim_' || v_target_nim,
        v_report.code,
        left(format('Status %s: %s', v_report.code, v_status_label), 150),
        left(new.note, 1000),
        'nim:' || v_target_nim,
        false
      )
      on conflict (id) do nothing;
    end loop;

    if new.status = 'diproses' then
      insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
      values (
        v_notif_prefix || '_teknisi',
        v_report.code,
        left('Tugas Baru ' || v_report.code, 150),
        left(format('%s (%s - %s): %s', v_report.title, v_report.building, v_report.room, new.note), 1000),
        'teknisi',
        false
      )
      on conflict (id) do nothing;
    end if;

    return new;
  end if;

  -- 2. Teknisi mengambil tugas atau memperbarui progres
  if new.role = 'Teknisi Sarpras UM' then
    for v_target_nim in
      select distinct u.nim
      from (
        select v_report.reporter_nim as nim
        union all
        select unnest(v_report.supporter_nims) as nim
      ) u
      where u.nim is not null and u.nim <> '' and u.nim <> 'deleted'
    loop
      insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
      values (
        v_notif_prefix || '_nim_' || v_target_nim,
        v_report.code,
        left(
          case when new.status = 'diproses'
            then format('Teknisi Ditugaskan (%s)', v_report.code)
            else format('Status %s: %s', v_report.code, v_status_label)
          end,
          150
        ),
        left(new.note, 1000),
        'nim:' || v_target_nim,
        false
      )
      on conflict (id) do nothing;
    end loop;

    insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
    values (
      v_notif_prefix || '_admin',
      v_report.code,
      left(
        case when new.status = 'diproses'
          then 'Tugas Diambil ' || v_report.code
          else format('Progres Teknisi %s: %s', v_report.code, v_status_label)
        end,
        150
      ),
      left(format('%s: %s', coalesce(v_report.assigned_technician, new.actor), new.note), 1000),
      'admin',
      false
    )
    on conflict (id) do nothing;

    return new;
  end if;

  -- 3. Mahasiswa reopen atau konfirmasi/ulasan selesai
  if new.role = 'Mahasiswa Pelapor' then
    if new.status = 'diproses' then
      insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
      values
        (
          v_notif_prefix || '_admin',
          v_report.code,
          left(format('Laporan %s Dibuka Kembali', v_report.code), 150),
          left(format('%s: %s', new.actor, new.note), 1000),
          'admin',
          false
        ),
        (
          v_notif_prefix || '_teknisi',
          v_report.code,
          left('Reopen Tugas ' || v_report.code, 150),
          left(format('%s: %s', new.actor, new.note), 1000),
          'teknisi',
          false
        )
      on conflict (id) do nothing;
    elsif new.status = 'selesai' then
      insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
      values (
        v_notif_prefix || '_admin',
        v_report.code,
        left(
          case when v_report.is_student_confirmed
            then format('Laporan %s Ditutup Pelapor', v_report.code)
            else 'Ulasan Baru ' || v_report.code
          end,
          150
        ),
        left(format('%s: %s', new.actor, new.note), 1000),
        'admin',
        false
      )
      on conflict (id) do nothing;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.notify_on_timeline_insert() from public, anon, authenticated;

drop trigger if exists report_timeline_notify_insert on public.report_timeline;
create trigger report_timeline_notify_insert
after insert on public.report_timeline
for each row execute function public.notify_on_timeline_insert();

-- Perbarui support_report() agar sekaligus membuat notifikasi pemantauan di server.
create or replace function public.support_report(p_report_id text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text;
  v_code text;
  v_room text;
begin
  select coalesce(nim, id::text) into v_key from public.profiles where id = auth.uid();
  if v_key is null then
    return false;
  end if;

  update public.reports
  set supporter_nims = array_append(supporter_nims, v_key),
      me_too_count = me_too_count + 1,
      updated_at = now()
  where id = p_report_id
    and status in ('dilaporkan', 'diproses', 'diperbaiki', 'selesai')
    and is_student_confirmed = false
    and reporter_nim <> v_key
    and not (v_key = any (supporter_nims))
  returning code, room into v_code, v_room;

  if not found then
    return false;
  end if;

  insert into public.notifications (id, report_code, title, message, recipient_scope, is_popup_shown)
  values (
    'notif_sup_' || p_report_id || '_' || v_key,
    v_code,
    left('Kamu Ikut Memantau ' || v_code, 150),
    left(format('Kamu menambahkan dukungan untuk kendala di %s. Update progres akan otomatis kamu terima.', v_room), 1000),
    'nim:' || v_key,
    true
  )
  on conflict (id) do nothing;

  return true;
end;
$$;

revoke execute on function public.support_report(text) from public, anon;
grant execute on function public.support_report(text) to authenticated;

