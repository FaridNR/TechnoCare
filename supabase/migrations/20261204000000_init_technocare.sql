-- Skema awal TechnoCare di Supabase (pengganti database SQLite lokal).
-- Akun login dikelola Supabase Auth; tabel profiles menyimpan data kampus per akun.

-- ---------------------------------------------------------------------------
-- Tabel
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text not null unique,
  role text not null check (role in ('admin', 'mahasiswa', 'teknisi')),
  name text not null,
  nim text unique,
  prodi text,
  created_at timestamptz not null default now()
);

create table public.buildings (
  name text primary key,
  sort_order integer not null default 0
);

create table public.categories (
  id text primary key,
  name text not null,
  icon text not null default 'category_outlined',
  sort_order integer not null default 0
);

create table public.reports (
  id text primary key,
  code text not null unique,
  reporter_id uuid default auth.uid() references public.profiles (id) on delete set null,
  reporter_name text not null,
  reporter_nim text not null,
  category_id text not null,
  category_name text not null,
  building text not null,
  room text not null,
  title text not null,
  description text not null,
  status text not null default 'dilaporkan'
    check (status in ('dilaporkan', 'diproses', 'diperbaiki', 'selesai', 'ditolak')),
  assigned_technician text,
  photos text[] not null default '{}',
  proof_photos text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  resolved_at timestamptz,
  rating smallint check (rating between 1 and 5),
  rating_comment text,
  me_too_count integer not null default 1,
  supporter_nims text[] not null default '{}',
  is_student_confirmed boolean not null default false
);

create index reports_created_at_idx on public.reports (created_at desc);
create index reports_reporter_id_idx on public.reports (reporter_id);

create table public.report_timeline (
  id bigint generated always as identity primary key,
  report_id text not null references public.reports (id) on delete cascade,
  status text not null,
  actor text not null,
  role text not null,
  note text not null,
  created_at timestamptz not null default now(),
  proof_photo_url text
);

create index report_timeline_report_idx on public.report_timeline (report_id, created_at);

create table public.notifications (
  id text primary key,
  report_code text not null,
  title text not null,
  message text not null,
  created_at timestamptz not null default now(),
  recipient_scope text not null default 'all',
  is_read boolean not null default false,
  is_popup_shown boolean not null default false
);

create index notifications_scope_idx on public.notifications (recipient_scope, created_at desc);

-- Nomor urut kode laporan per tahun (LP-2026-0001). Hanya disentuh trigger.
create table public.report_counters (
  year integer primary key,
  last_seq integer not null
);

-- ---------------------------------------------------------------------------
-- Fungsi bantu untuk RLS
-- ---------------------------------------------------------------------------

create function public.app_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select role from public.profiles where id = auth.uid()
$$;

create function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.app_role() in ('admin', 'teknisi'), false)
$$;

-- Penerima notifikasi untuk akun yang sedang login: 'admin', 'teknisi', atau 'nim:<nim>'.
create function public.my_scope()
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

-- ---------------------------------------------------------------------------
-- Trigger laporan
-- ---------------------------------------------------------------------------

-- Kode laporan dibuat di server supaya dua HP yang melapor bersamaan tidak dapat kode sama.
-- Laporan dari aplikasi selalu mulai dari tahap awal, apa pun isi kolom yang dikirim.
create function public.prepare_new_report()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_year integer := extract(year from (now() at time zone 'Asia/Makassar'))::integer;
  v_seq integer;
begin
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

create trigger reports_prepare_new
before insert on public.reports
for each row execute function public.prepare_new_report();

-- Mahasiswa hanya boleh mengubah status, konfirmasi, dan rating laporannya sendiri.
-- Dukungan "saya juga" lewat fungsi support_report(), bukan update langsung.
create function public.guard_report_update()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_editable text[] := array['status', 'is_student_confirmed', 'resolved_at', 'rating', 'rating_comment', 'updated_at'];
begin
  if current_user <> 'authenticated' or public.is_staff() then
    return new;
  end if;

  if (to_jsonb(new) - v_editable) <> (to_jsonb(old) - v_editable) then
    raise exception 'Kolom laporan ini hanya bisa diubah petugas sarpras'
      using errcode = '42501';
  end if;

  if new.status <> old.status
     and not (old.status = 'selesai' and new.status = 'diproses')
     and not (old.status = 'dilaporkan' and new.status = 'ditolak') then
    raise exception 'Perubahan status % ke % tidak diizinkan untuk pelapor', old.status, new.status
      using errcode = '42501';
  end if;

  return new;
end;
$$;

create trigger reports_guard_update
before update on public.reports
for each row execute function public.guard_report_update();

-- "Saya juga mengalami": menambah pendukung tanpa memberi akses update penuh ke laporan orang lain.
create function public.support_report(p_report_id text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text;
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
    and reporter_nim <> v_key
    and not (v_key = any (supporter_nims));

  return found;
end;
$$;

revoke execute on function public.support_report(text) from public, anon;
grant execute on function public.support_report(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.buildings enable row level security;
alter table public.categories enable row level security;
alter table public.reports enable row level security;
alter table public.report_timeline enable row level security;
alter table public.notifications enable row level security;
alter table public.report_counters enable row level security;

-- Akun tanpa baris profiles (misal hasil sign up liar) tidak bisa membaca apa pun.
create policy "profil terbaca oleh akun terdaftar" on public.profiles
  for select to authenticated using (public.app_role() is not null);
create policy "admin mengubah profil" on public.profiles
  for update to authenticated
  using (public.app_role() = 'admin') with check (public.app_role() = 'admin');

create policy "gedung terbaca oleh akun terdaftar" on public.buildings
  for select to authenticated using (public.app_role() is not null);
create policy "admin mengelola gedung" on public.buildings
  for all to authenticated
  using (public.app_role() = 'admin') with check (public.app_role() = 'admin');

create policy "kategori terbaca oleh akun terdaftar" on public.categories
  for select to authenticated using (public.app_role() is not null);
create policy "admin mengelola kategori" on public.categories
  for all to authenticated
  using (public.app_role() = 'admin') with check (public.app_role() = 'admin');

create policy "laporan terbaca oleh akun terdaftar" on public.reports
  for select to authenticated using (public.app_role() is not null);
create policy "pelapor membuat laporan atas namanya" on public.reports
  for insert to authenticated with check (reporter_id = auth.uid());
create policy "petugas atau pelapor mengubah laporan" on public.reports
  for update to authenticated
  using (public.is_staff() or reporter_id = auth.uid())
  with check (public.is_staff() or reporter_id = auth.uid());

create policy "linimasa terbaca oleh akun terdaftar" on public.report_timeline
  for select to authenticated using (public.app_role() is not null);
create policy "petugas atau pelapor menambah linimasa" on public.report_timeline
  for insert to authenticated
  with check (
    public.is_staff()
    or exists (
      select 1 from public.reports r
      where r.id = report_id and r.reporter_id = auth.uid()
    )
  );

create policy "notifikasi milik penerima" on public.notifications
  for select to authenticated
  using (recipient_scope in (public.my_scope(), 'all'));
create policy "akun terdaftar mengirim notifikasi" on public.notifications
  for insert to authenticated with check (public.app_role() is not null);
create policy "penerima menandai notifikasi" on public.notifications
  for update to authenticated
  using (recipient_scope in (public.my_scope(), 'all'))
  with check (recipient_scope in (public.my_scope(), 'all'));

-- Penerima hanya boleh mengubah status baca, bukan isi notifikasi.
revoke update on public.notifications from authenticated;
grant update (is_read, is_popup_shown) on public.notifications to authenticated;

-- report_counters sengaja tanpa policy: hanya trigger (security definer) yang menyentuhnya.

-- ---------------------------------------------------------------------------
-- Realtime
-- ---------------------------------------------------------------------------

alter publication supabase_realtime add table
  public.profiles,
  public.buildings,
  public.categories,
  public.reports,
  public.report_timeline,
  public.notifications;

-- ---------------------------------------------------------------------------
-- Storage: foto laporan dan foto bukti perbaikan
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'report-photos',
  'report-photos',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
)
on conflict (id) do nothing;

-- Bucket publik untuk dibaca; upload hanya ke folder milik akun sendiri (<uid>/...).
create policy "upload foto ke folder sendiri" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'report-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
