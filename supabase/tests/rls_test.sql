-- Uji aturan akses TechnoCare. Jalankan: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(17);

-- Akun uji
insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a1', 'uji-admin@technocare.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000b1', 'uji-teknisi@technocare.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000c1', 'uji-mhs1@technocare.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000c2', 'uji-mhs2@technocare.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d1', 'uji-liar@technocare.local', 'authenticated', 'authenticated');

insert into public.profiles (id, username, role, name, nim) values
  ('00000000-0000-0000-0000-0000000000a1', 'uji-admin', 'admin', 'Admin Uji', null),
  ('00000000-0000-0000-0000-0000000000b1', 'uji-teknisi', 'teknisi', 'Teknisi Uji', null),
  ('00000000-0000-0000-0000-0000000000c1', '9900001', 'mahasiswa', 'Mahasiswa Satu', '9900001'),
  ('00000000-0000-0000-0000-0000000000c2', '9900002', 'mahasiswa', 'Mahasiswa Dua', '9900002');

insert into public.buildings (name, sort_order) values ('Gedung Uji', 99) on conflict do nothing;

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
  ('n_uji_mhs1', 'LP-UJI', 'Untuk mhs1', 'x', 'nim:9900001'),
  ('n_uji_mhs2', 'LP-UJI', 'Untuk mhs2', 'x', 'nim:9900002');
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

-- Admin mengelola master data
select pg_temp.login_as('00000000-0000-0000-0000-0000000000a1');
insert into public.buildings (name, sort_order) values ('Gedung Baru Uji', 101);
select is((select count(*) from public.buildings where name = 'Gedung Baru Uji'), 1::bigint, 'admin bisa menambah gedung');
select results_eq(
  $$ select id from public.notifications where id like 'n_uji_%' order by id $$,
  $$ values ('n_uji_admin'::text) $$,
  'admin hanya melihat notifikasi admin');

select * from finish();
rollback;
