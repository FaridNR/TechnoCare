-- Hardening keamanan TechnoCare (Poin 2, 3, 4, dan 5):
-- 2. Mencegah spoofing reporter_name/reporter_nim di reports dan actor/role/status di report_timeline.
-- 3. Mengunci state machine dan pemisahan peran (mahasiswa vs teknisi vs admin) di guard_report_update().
-- 4. Menambahkan tabel rate limit login server-side (auth_login_attempts) khusus service_role.
-- 5. Menambahkan fungsi atomik anonymize_deleted_student() (timeline + supporter_nims + reports + notifikasi)
--    serta memperketat SELECT RLS reports & report_timeline agar laporan ditolak/batal milik orang lain tertutup.

-- ---------------------------------------------------------------------------
-- Poin 2a: Paksa identitas pelapor dari public.profiles saat INSERT reports
-- ---------------------------------------------------------------------------

create or replace function public.prepare_new_report()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_year integer := extract(year from (now() at time zone 'Asia/Makassar'))::integer;
  v_seq integer;
  v_profile record;
begin
  if current_user = 'authenticated' then
    select name, nim, username into v_profile
    from public.profiles
    where id = auth.uid();

    if not found then
      raise exception 'Profil pelapor tidak ditemukan'
        using errcode = '42501';
    end if;

    new.reporter_id := auth.uid();
    new.reporter_name := v_profile.name;
    new.reporter_nim := coalesce(v_profile.nim, v_profile.username);
  end if;

  insert into public.report_counters as c (year, last_seq)
  values (v_year, 1)
  on conflict (year) do update set last_seq = c.last_seq + 1
  returning last_seq into v_seq;

  new.code := format('LP-%s-%s', v_year, lpad(v_seq::text, 4, '0'));
  new.status := 'dilaporkan';
  new.assigned_technician := null;
  new.proof_photos := '{}';
  new.resolved_at := null;
  new.rating := null;
  new.rating_comment := null;
  new.me_too_count := 1;
  new.supporter_nims := '{}';
  new.is_student_confirmed := false;
  return new;
end;
$$;

revoke execute on function public.prepare_new_report() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Poin 2b: Paksa actor, role, dan status valid saat INSERT report_timeline
-- ---------------------------------------------------------------------------

create or replace function public.guard_report_timeline_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile record;
  v_report record;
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

drop trigger if exists report_timeline_guard_insert on public.report_timeline;
create trigger report_timeline_guard_insert
before insert on public.report_timeline
for each row execute function public.guard_report_timeline_insert();

-- ---------------------------------------------------------------------------
-- Poin 3: State machine ketat & pemisahan peran pada UPDATE public.reports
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

  v_role := public.app_role();

  if v_role = 'mahasiswa' then
    if old.reporter_id is distinct from auth.uid() then
      raise exception 'Mahasiswa hanya dapat mengubah laporannya sendiri'
        using errcode = '42501';
    end if;

    if (to_jsonb(new) - v_student_editable) <> (to_jsonb(old) - v_student_editable) then
      raise exception 'Kolom laporan ini hanya bisa diubah petugas sarpras'
        using errcode = '42501';
    end if;

    -- Tiket yang sudah dikonfirmasi selesai terkunci statusnya; hanya rating/ulasan yang boleh diperbarui.
    if old.is_student_confirmed then
      if new.status <> old.status
         or new.is_student_confirmed <> true
         or new.resolved_at is distinct from old.resolved_at then
        raise exception 'Laporan yang sudah dikonfirmasi selesai tidak dapat diubah statusnya'
          using errcode = '42501';
      end if;
      return new;
    end if;

    -- Tahap 1 (dilaporkan): pelapor hanya boleh membatalkan (dilaporkan -> ditolak).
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

    -- Tahap 4 (selesai, belum dikonfirmasi): pelapor boleh konfirmasi tuntas, reopen ke diproses, atau memberi rating.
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

-- ---------------------------------------------------------------------------
-- Poin 4: Tabel server-side rate limiting untuk Edge Function auth-login
-- ---------------------------------------------------------------------------

create table if not exists public.auth_login_attempts (
  key text primary key,
  attempts integer not null default 0,
  window_started_at timestamptz not null default now(),
  locked_until timestamptz
);

alter table public.auth_login_attempts enable row level security;
-- Tanpa policy RLS: hanya service_role (Edge Function auth-login) yang dapat mengakses tabel ini.

-- ---------------------------------------------------------------------------
-- Poin 5: Anonimisasi akun terhapus secara atomik + perketat SELECT RLS reports
-- ---------------------------------------------------------------------------

create or replace function public.anonymize_deleted_student(
  p_user_id uuid,
  p_nim text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nim text := nullif(trim(coalesce(p_nim, '')), '');
begin
  -- 1. Anonimkan identitas pelapor pada laporan miliknya.
  update public.reports
  set reporter_name = 'Pelapor (Akun Dihapus)',
      reporter_nim = 'deleted'
  where reporter_id = p_user_id;

  -- 2. Anonimkan nama/NIM pelapor pada riwayat timeline laporan miliknya.
  update public.report_timeline t
  set actor = 'Pelapor (Akun Dihapus)'
  from public.reports r
  where t.report_id = r.id
    and r.reporter_id = p_user_id
    and t.role = 'Mahasiswa Pelapor';

  -- 3. Hapus NIM dari daftar pendukung laporan lain dan hapus notifikasi pribadinya.
  if v_nim is not null then
    update public.reports
    set supporter_nims = array_remove(supporter_nims, v_nim)
    where v_nim = any (supporter_nims);

    delete from public.notifications
    where recipient_scope = 'nim:' || v_nim;
  end if;
end;
$$;

revoke execute on function public.anonymize_deleted_student(uuid, text) from public, anon, authenticated;

-- Mahasiswa tidak dapat melihat laporan berstatus ditolak/dibatalkan milik mahasiswa lain.
drop policy if exists "laporan terbaca oleh akun terdaftar" on public.reports;
drop policy if exists "laporan terbaca oleh petugas, pelapor, atau transparansi aktif" on public.reports;
create policy "laporan terbaca oleh petugas, pelapor, atau transparansi aktif" on public.reports
  for select to authenticated
  using (
    public.is_staff()
    or reporter_id = auth.uid()
    or (
      public.app_role() = 'mahasiswa'
      and status in ('dilaporkan', 'diproses', 'diperbaiki', 'selesai')
    )
  );

drop policy if exists "linimasa terbaca oleh akun terdaftar" on public.report_timeline;
drop policy if exists "linimasa terbaca sesuai akses laporan" on public.report_timeline;
create policy "linimasa terbaca sesuai akses laporan" on public.report_timeline
  for select to authenticated
  using (
    public.is_staff()
    or exists (
      select 1 from public.reports r
      where r.id = report_timeline.report_id
        and (
          r.reporter_id = auth.uid()
          or (
            public.app_role() = 'mahasiswa'
            and r.status in ('dilaporkan', 'diproses', 'diperbaiki', 'selesai')
          )
        )
    )
  );

