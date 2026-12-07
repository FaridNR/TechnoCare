-- Uji aturan akses TechnoCare (RLS, trigger registrasi mahasiswa, dan guard profil).
-- Jalankan: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(29);

-- Akun uji internal (managed_by = admin agar melewati trigger pendaftaran publik mahasiswa)
insert into auth.users (id, email, aud, role, raw_app_meta_data) values
  ('00000000-0000-0000-0000-0000000000a1', 'uji-admin@technocare.local', 'authenticated', 'authenticated', '{"managed_by": "admin"}'),
  ('00000000-0000-0000-0000-0000000000b1', 'uji-teknisi@technocare.local', 'authenticated', 'authenticated', '{"managed_by": "admin"}'),
  ('00000000-0000-0000-0000-0000000000c1', 'uji-mhs1@students.universitasmulia.ac.id', 'authenticated', 'authenticated', '{"managed_by": "admin"}'),
  ('00000000-0000-0000-0000-0000000000c2', 'uji-mhs2@students.universitasmulia.ac.id', 'authenticated', 'authenticated', '{"managed_by": "admin"}'),
  ('00000000-0000-0000-0000-0000000000d1', 'uji-liar@technocare.local', 'authenticated', 'authenticated', '{"managed_by": "admin"}');

insert into public.profiles (id, username, role, name, nim, prodi, email, phone) values
  ('00000000-0000-0000-0000-0000000000a1', 'uji-admin', 'admin', 'Admin Uji', null, null, null, null),
  ('00000000-0000-0000-0000-0000000000b1', 'uji-teknisi', 'teknisi', 'Teknisi Uji', null, null, null, null),
  ('00000000-0000-0000-0000-0000000000c1', '9900001', 'mahasiswa', 'Mahasiswa Satu', '9900001', 'S1 Informatika', 'uji-mhs1@students.universitasmulia.ac.id', '081200000001'),
  ('00000000-0000-0000-0000-0000000000c2', '9900002', 'mahasiswa', 'Mahasiswa Dua', '9900002', 'S1 Informatika', 'uji-mhs2@students.universitasmulia.ac.id', '081200000002');

insert into public.buildings (name, sort_order) values ('Gedung Uji', 99) on conflict do nothing;

-- Uji trigger pendaftaran publik mahasiswa (handle_new_user)
select throws_ok(
  $$ insert into auth.users (id, email, aud, role, raw_user_meta_data) values (
       '00000000-0000-0000-0000-0000000000e1',
       'luar@gmail.com',
       'authenticated',
       'authenticated',
       '{"name":"Orang Luar","nim":"9900099","prodi":"S1 Informatika","phone":"081299999999"}'::jsonb
     ) $$,
  '22023', null, 'pendaftaran publik dengan email non-kampus ditolak');

select throws_ok(
  $$ insert into auth.users (id, email, aud, role, raw_user_meta_data) values (
       '00000000-0000-0000-0000-0000000000e2',
       'duplikat@students.universitasmulia.ac.id',
       'authenticated',
       'authenticated',
       '{"name":"Duplikat NIM","nim":"9900001","prodi":"S1 Informatika","phone":"081299999998"}'::jsonb
     ) $$,
  '23505', null, 'pendaftaran publik dengan NIM duplikat ditolak');

-- Pendaftaran email kampus valid selalu mengunci role = mahasiswa walau metadata mengirim role = admin
insert into auth.users (id, email, aud, role, raw_user_meta_data) values (
  '00000000-0000-0000-0000-0000000000e3',
  'mhsbaru@students.universitasmulia.ac.id',
  'authenticated',
  'authenticated',
  '{"name":"Mahasiswa Baru","nim":"9900003","prodi":"S1 Hukum","phone":"081233334444","role":"admin"}'::jsonb
);
select is(
  (select role from public.profiles where id = '00000000-0000-0000-0000-0000000000e3'),
  'mahasiswa',
  'pendaftaran publik mahasiswa mengabaikan upaya eskalasi role di metadata'
);

create function pg_temp.login_as(p_id text) returns void language sql as $$
  select set_config('request.jwt.claim.sub', p_id, true);
  select set_config('request.jwt.claims', json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;

-- Akun tanpa profil (hasil sign up liar) tidak melihat data apa pun
select pg_temp.login_as('00000000-0000-0000-0000-0000000000d1');
select is((select count(*) from public.buildings), 0::bigint, 'akun tanpa profil tidak bisa membaca gedung');

-- Mahasiswa 1 membuat laporan; server menentukan kode dan status awal
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c1');
select ok((select count(*) from public.buildings) > 0, 'mahasiswa bisa membaca gedung');

-- Mahasiswa 1 hanya boleh melihat profil miliknya sendiri (PII mahasiswa lain tertutup)
select is(
  (select count(*) from public.profiles),
  1::bigint,
  'mahasiswa hanya bisa melihat profil miliknya sendiri (anti-PII exposure)'
);

-- Mahasiswa boleh mengubah phone & prodi sendiri, tapi dilarang eskalasi role atau mengubah NIM
update public.profiles
set phone = '081377778888', prodi = 'S1 Sistem Informasi'
where id = '00000000-0000-0000-0000-0000000000c1';
select is(
  (select phone from public.profiles where id = '00000000-0000-0000-0000-0000000000c1'),
  '081377778888',
  'mahasiswa bisa memperbarui nomor telepon miliknya sendiri'
);
select throws_ok(
  $$ update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-0000000000c1' $$,
  '42501', null, 'mahasiswa tidak bisa eskalasi role ke admin');
select throws_ok(
  $$ update public.profiles set nim = '9999999' where id = '00000000-0000-0000-0000-0000000000c1' $$,
  '42501', null, 'mahasiswa tidak bisa mengubah NIM miliknya');
update public.profiles set phone = '081999999999' where id = '00000000-0000-0000-0000-0000000000c2';
select is(
  (select phone from public.profiles where id = '00000000-0000-0000-0000-0000000000c2'),
  '081200000002',
  'mahasiswa tidak bisa mengubah profil mahasiswa lain'
);

insert into public.reports (id, code, reporter_name, reporter_nim, category_id, category_name,
  building, room, title, description, status, assigned_technician)
values ('rep_uji_1', 'KODE-PALSU', 'Mahasiswa Satu', '9900001', 'cat_ac', 'AC', 'Gedung Uji', 'R101',
  'AC mati', 'Tidak dingin', 'selesai', 'Orang Lain');

select matches((select code from public.reports where id = 'rep_uji_1'), '^LP-\d{4}-\d{4}$', 'kode laporan dibuat server');
select is((select status from public.reports where id = 'rep_uji_1'), 'dilaporkan', 'status awal dipaksa dilaporkan');
select is((select assigned_technician from public.reports where id = 'rep_uji_1'), null, 'teknisi tidak bisa diisi pelapor');

select throws_ok(
  $$ update public.reports set assigned_technician = 'Saya Sendiri' where id = 'rep_uji_1' $$,
  '42501', null, 'pelapor tidak bisa mengisi teknisi');
select throws_ok(
  $$ update public.reports set status = 'selesai' where id = 'rep_uji_1' $$,
  '42501', null, 'pelapor tidak bisa melompat ke selesai');
select throws_ok(
  $$ insert into public.buildings (name, sort_order) values ('Gedung Liar', 100) $$,
  '42501', null, 'mahasiswa tidak bisa menambah gedung');

insert into public.notifications (id, report_code, title, message, recipient_scope) values
  ('n_uji_admin', 'LP-UJI', 'Untuk admin', 'x', 'admin'),
  ('n_uji_mhs1', 'LP-UJI', 'Untuk mhs1', 'x', 'nim:9900001');
select throws_ok(
  $$ insert into public.notifications (id, report_code, title, message, recipient_scope)
     values ('n_uji_spoof_other', 'LP-UJI', 'Palsu', 'x', 'nim:9900002') $$,
  '42501', null, 'mahasiswa tidak bisa mengirim notifikasi ke NIM mahasiswa lain');
select throws_ok(
  $$ insert into public.notifications (id, report_code, title, message, recipient_scope)
     values ('n_uji_spoof_all', 'LP-UJI', 'Broadcast Palsu', 'x', 'all') $$,
  '42501', null, 'mahasiswa tidak bisa mengirim notifikasi broadcast all');
select results_eq(
  $$ select id from public.notifications where id like 'n_uji_%' order by id $$,
  $$ values ('n_uji_mhs1'::text) $$,
  'mahasiswa hanya melihat notifikasinya sendiri');
select throws_ok(
  $$ update public.notifications set title = 'Diubah' where id = 'n_uji_mhs1' $$,
  '42501', null, 'isi notifikasi tidak bisa diubah penerima');

-- Mahasiswa 2: tidak bisa mengubah laporan orang lain, tapi bisa ikut mendukung sekali
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c2');
update public.reports set rating = 1 where id = 'rep_uji_1';
select is((select rating from public.reports where id = 'rep_uji_1'), null, 'laporan orang lain tidak tersentuh');
select ok(public.support_report('rep_uji_1'), 'dukungan pertama diterima');
select ok(not public.support_report('rep_uji_1'), 'dukungan kedua ditolak');

-- Teknisi memproses laporan
select pg_temp.login_as('00000000-0000-0000-0000-0000000000b1');
update public.reports set status = 'diperbaiki', assigned_technician = 'Andi' where id = 'rep_uji_1';
select is((select assigned_technician from public.reports where id = 'rep_uji_1'), 'Andi', 'teknisi bisa mengisi teknisi');
select is((select me_too_count from public.reports where id = 'rep_uji_1'), 2, 'jumlah pendukung bertambah');

-- Admin mengelola master data & profil teknisi, tapi read-only terhadap profil mahasiswa
select pg_temp.login_as('00000000-0000-0000-0000-0000000000a1');
update public.profiles set name = 'Diubah Admin' where id = '00000000-0000-0000-0000-0000000000c1';
select is(
  (select name from public.profiles where id = '00000000-0000-0000-0000-0000000000c1'),
  'Mahasiswa Satu',
  'admin tidak bisa mengubah profil mahasiswa (read-only)'
);
update public.profiles set name = 'Teknisi Senior Uji' where id = '00000000-0000-0000-0000-0000000000b1';
select is(
  (select name from public.profiles where id = '00000000-0000-0000-0000-0000000000b1'),
  'Teknisi Senior Uji',
  'admin bisa mengubah nama profil teknisi'
);
insert into public.buildings (name, sort_order) values ('Gedung Baru Uji', 101);
select is((select count(*) from public.buildings where name = 'Gedung Baru Uji'), 1::bigint, 'admin bisa menambah gedung');
select results_eq(
  $$ select id from public.notifications where id like 'n_uji_%' order by id $$,
  $$ values ('n_uji_admin'::text) $$,
  'admin hanya melihat notifikasi admin');

select * from finish();
rollback;
