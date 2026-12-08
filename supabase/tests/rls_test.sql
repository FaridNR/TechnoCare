-- Uji aturan akses TechnoCare (RLS, trigger registrasi mahasiswa, dan guard profil).
-- Jalankan: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(53);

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
       '00000000-0000-0000-0000-0000000000e4',
       'attacker@evil.com@students.universitasmulia.ac.id',
       'authenticated',
       'authenticated',
       '{"name":"Email Aneh","nim":"9900098","prodi":"S1 Informatika","phone":"081299999997"}'::jsonb
     ) $$,
  '22023', null, 'regex email kampus menolak alamat ganda yang tidak valid');

-- Pendaftaran publik belum terverifikasi OTP tidak boleh membuat baris public.profiles (anti-squatting)
insert into auth.users (id, email, aud, role, raw_user_meta_data) values (
  '00000000-0000-0000-0000-0000000000e2',
  'squatter@students.universitasmulia.ac.id',
  'authenticated',
  'authenticated',
  '{"name":"Squatter","nim":"9900001","prodi":"S1 Informatika","phone":"081299999998","role":"admin"}'::jsonb
);
select is(
  (select count(*) from public.profiles where id = '00000000-0000-0000-0000-0000000000e2'),
  0::bigint,
  'pendaftaran publik belum terverifikasi OTP tidak membuat profil (anti-squatting NIM/email)'
);

-- Akun yang sudah verifikasi OTP (email_confirmed_at terisi) siap melengkapi profil via RPC
insert into auth.users (id, email, aud, role, email_confirmed_at) values (
  '00000000-0000-0000-0000-0000000000e3',
  'mhsbaru@students.universitasmulia.ac.id',
  'authenticated',
  'authenticated',
  now()
);

create function pg_temp.login_as(p_id text) returns void language sql as $$
  select set_config('request.jwt.claim.sub', p_id, true);
  select set_config('request.jwt.claims', json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;

-- Akun tanpa profil (hasil sign up liar) tidak melihat data apa pun
select pg_temp.login_as('00000000-0000-0000-0000-0000000000d1');
select is((select count(*) from public.buildings), 0::bigint, 'akun tanpa profil tidak bisa membaca gedung');

-- complete_student_profile menolak akun belum verifikasi OTP, menolak NIM duplikat, dan mengunci role=mahasiswa
select pg_temp.login_as('00000000-0000-0000-0000-0000000000e2');
select throws_ok(
  $$ select public.complete_student_profile('Squatter', '9900099', 'S1 Informatika', '081299999998') $$,
  '42501', null, 'complete_student_profile menolak akun yang belum verifikasi OTP');

select pg_temp.login_as('00000000-0000-0000-0000-0000000000e3');
select throws_ok(
  $$ select public.complete_student_profile('Duplikat NIM', '9900001', 'S1 Informatika', '081233334444') $$,
  '23505', null, 'complete_student_profile menolak NIM duplikat');
select public.complete_student_profile('Mahasiswa Baru', '9900003', 'S1 Hukum', '081233334444');
select is(
  (select role from public.profiles where id = '00000000-0000-0000-0000-0000000000e3'),
  'mahasiswa',
  'complete_student_profile membuat profil mahasiswa setelah OTP terverifikasi'
);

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
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c2');
select is(
  (select phone from public.profiles where id = '00000000-0000-0000-0000-0000000000c2'),
  '081200000002',
  'mahasiswa tidak bisa mengubah profil mahasiswa lain'
);
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c1');

-- Mahasiswa 1 mengirim nama/NIM palsu saat insert; server wajib menimpanya dengan profil asli (Poin 2)
insert into public.reports (id, code, reporter_name, reporter_nim, category_id, category_name,
  building, room, title, description, status, assigned_technician)
values ('rep_uji_1', 'KODE-PALSU', 'Admin Palsu', '9999999', 'cat_ac', 'AC', 'Gedung Uji', 'R101',
  'AC mati', 'Tidak dingin', 'selesai', 'Orang Lain');

select matches((select code from public.reports where id = 'rep_uji_1'), '^LP-\d{4}-\d{4}$', 'kode laporan dibuat server');
select is((select status from public.reports where id = 'rep_uji_1'), 'dilaporkan', 'status awal dipaksa dilaporkan');
select is((select assigned_technician from public.reports where id = 'rep_uji_1'), null, 'teknisi tidak bisa diisi pelapor');
select is((select reporter_name from public.reports where id = 'rep_uji_1'), 'Mahasiswa Satu', 'reporter_name dipaksa dari profil asli');
select is((select reporter_nim from public.reports where id = 'rep_uji_1'), '9900001', 'reporter_nim dipaksa dari profil asli');

-- Poin 2b: Timeline tidak bisa memalsukan actor/role atau menyuntik status tidak sesuai
insert into public.report_timeline (report_id, status, actor, role, note, proof_photo_url)
values ('rep_uji_1', 'dilaporkan', 'Admin Palsu', 'Unit Sarana & Prasarana UM', 'Laporan masuk', 'https://evil.example/a.jpg');
select is(
  (select role from public.report_timeline where report_id = 'rep_uji_1' limit 1),
  'Mahasiswa Pelapor',
  'role timeline mahasiswa dipaksa Mahasiswa Pelapor'
);
select is(
  (select proof_photo_url from public.report_timeline where report_id = 'rep_uji_1' limit 1),
  null,
  'mahasiswa tidak bisa menyuntik proof_photo_url pada timeline'
);
select throws_ok(
  $$ insert into public.report_timeline (report_id, status, actor, role, note)
     values ('rep_uji_1', 'selesai', 'Admin Palsu', 'Unit Sarana & Prasarana UM', 'Palsu selesai') $$,
  '42501', null, 'mahasiswa tidak bisa menyisipkan timeline status selesai saat laporan masih dilaporkan');

select throws_ok(
  $$ update public.reports set assigned_technician = 'Saya Sendiri' where id = 'rep_uji_1' $$,
  '42501', null, 'pelapor tidak bisa mengisi teknisi');
select throws_ok(
  $$ update public.reports set status = 'selesai' where id = 'rep_uji_1' $$,
  '42501', null, 'pelapor tidak bisa melompat ke selesai');
select throws_ok(
  $$ update public.reports set is_student_confirmed = true, rating = 5, rating_comment = 'Palsu' where id = 'rep_uji_1' $$,
  '42501', null, 'pelapor tidak bisa konfirmasi selesai saat status masih dilaporkan');
select throws_ok(
  $$ insert into public.buildings (name, sort_order) values ('Gedung Liar', 100) $$,
  '42501', null, 'mahasiswa tidak bisa menambah gedung');
select is(
  (select count(*) from public.auth_login_attempts),
  0::bigint,
  'authenticated tidak bisa membaca tabel rate limit auth_login_attempts'
);

-- Poin 7: Validasi panjang kolom & allowlist URL foto Storage
select throws_ok(
  $$ insert into public.reports (id, code, reporter_name, reporter_nim, category_id, category_name,
       building, room, title, description, photos)
     values ('rep_uji_url_liar', 'X', 'Mahasiswa Satu', '9900001', 'cat_ac', 'AC', 'Gedung Uji', 'R101',
       'URL liar', 'Coba tracker eksternal', array['https://evil.example/pixel.jpg']) $$,
  '23514', null, 'URL foto eksternal non-Storage Supabase ditolak');
select throws_ok(
  $$ insert into public.reports (id, code, reporter_name, reporter_nim, category_id, category_name,
       building, room, title, description)
     values ('rep_uji_panjang', 'X', 'Mahasiswa Satu', '9900001', 'cat_ac', 'AC', 'Gedung Uji', 'R101',
       repeat('A', 200), 'Judul terlalu panjang') $$,
  '23514', null, 'judul laporan melebihi batas 150 karakter ditolak');

-- Poin 6: Client tidak boleh INSERT langsung ke public.notifications (hanya via trigger server)
select throws_ok(
  $$ insert into public.notifications (id, report_code, title, message, recipient_scope)
     values ('n_uji_spam_admin', 'LP-UJI', 'Spam', 'x', 'admin') $$,
  '42501', null, 'mahasiswa tidak bisa INSERT langsung notifikasi spam ke admin');
select throws_ok(
  $$ insert into public.notifications (id, report_code, title, message, recipient_scope)
     values ('n_uji_spoof_other', 'LP-UJI', 'Palsu', 'x', 'nim:9900002') $$,
  '42501', null, 'mahasiswa tidak bisa mengirim notifikasi ke NIM mahasiswa lain');
select throws_ok(
  $$ insert into public.notifications (id, report_code, title, message, recipient_scope)
     values ('n_uji_spoof_all', 'LP-UJI', 'Broadcast Palsu', 'x', 'all') $$,
  '42501', null, 'mahasiswa tidak bisa mengirim notifikasi broadcast all');
select is(
  (select count(*) from public.notifications where id = 'notif_new_rep_uji_1'),
  0::bigint,
  'mahasiswa tidak melihat notifikasi admin hasil trigger'
);

-- Poin 5: Laporan ditolak milik mahasiswa 1 tidak terlihat mahasiswa 2
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c1');
insert into public.reports (id, code, reporter_name, reporter_nim, category_id, category_name,
  building, room, title, description)
values ('rep_uji_batal', 'X', 'Mahasiswa Satu', '9900001', 'cat_ac', 'AC', 'Gedung Uji', 'R102',
  'Dibatalkan', 'Salah kamar');
update public.reports set status = 'ditolak' where id = 'rep_uji_batal';

-- Mahasiswa 2: tidak bisa mengubah laporan orang lain, tidak melihat laporan ditolak orang lain, tapi bisa ikut mendukung sekali
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c2');
select is((select count(*) from public.reports where id = 'rep_uji_batal'), 0::bigint, 'mahasiswa tidak melihat laporan ditolak milik mahasiswa lain');
update public.reports set rating = 1 where id = 'rep_uji_1';
select is((select rating from public.reports where id = 'rep_uji_1'), null, 'laporan orang lain tidak tersentuh');
select ok(public.support_report('rep_uji_1'), 'dukungan pertama diterima');
select ok(not public.support_report('rep_uji_1'), 'dukungan kedua ditolak');
select is(
  (select count(*) from public.notifications where id = 'notif_sup_rep_uji_1_9900002'),
  1::bigint,
  'support_report membuat notifikasi otomatis untuk pendukung'
);
select throws_ok(
  $$ update public.notifications set title = 'Diubah' where id = 'notif_sup_rep_uji_1_9900002' $$,
  '42501', null, 'isi notifikasi tidak bisa diubah penerima');

-- Poin 3: Teknisi tidak bisa melewati verifikasi admin atau mengubah judul/rating
select pg_temp.login_as('00000000-0000-0000-0000-0000000000b1');
select throws_ok(
  $$ update public.reports set status = 'diperbaiki', assigned_technician = 'Andi' where id = 'rep_uji_1' $$,
  '42501', null, 'teknisi tidak bisa melompat langsung dari dilaporkan ke diperbaiki');

-- Admin meneruskan laporan (dilaporkan -> diproses), lalu teknisi memproses (diproses -> diperbaiki -> selesai)
select pg_temp.login_as('00000000-0000-0000-0000-0000000000a1');
update public.reports set status = 'diproses' where id = 'rep_uji_1';
select is((select status from public.reports where id = 'rep_uji_1'), 'diproses', 'admin bisa meneruskan dilaporkan ke diproses');

select pg_temp.login_as('00000000-0000-0000-0000-0000000000b1');
select throws_ok(
  $$ update public.reports set title = 'Judul Diubah Teknisi' where id = 'rep_uji_1' $$,
  '42501', null, 'teknisi tidak bisa mengubah kolom judul laporan');
update public.reports set status = 'diperbaiki', assigned_technician = 'Andi' where id = 'rep_uji_1';
select is((select assigned_technician from public.reports where id = 'rep_uji_1'), 'Andi', 'teknisi bisa mengisi teknisi');
select is((select me_too_count from public.reports where id = 'rep_uji_1'), 2, 'jumlah pendukung bertambah');
select throws_ok(
  $$ update public.reports set status = 'selesai', assigned_technician = 'Orang Lain' where id = 'rep_uji_1' $$,
  '42501', null, 'nama teknisi terkunci dan tidak bisa diubah di tahap selanjutnya');
update public.reports set status = 'selesai' where id = 'rep_uji_1';

-- Mahasiswa 1 mengonfirmasi selesai, setelah itu tiket terkunci (tidak bisa reopen lagi)
select pg_temp.login_as('00000000-0000-0000-0000-0000000000c1');
update public.reports set is_student_confirmed = true, rating = 5, rating_comment = 'Sudah dingin', resolved_at = now() where id = 'rep_uji_1';
select throws_ok(
  $$ update public.reports set status = 'diproses', is_student_confirmed = false where id = 'rep_uji_1' $$,
  '42501', null, 'laporan yang sudah dikonfirmasi selesai tidak bisa dibuka kembali');

-- Admin mengelola master data & profil teknisi, tapi read-only terhadap profil mahasiswa
select pg_temp.login_as('00000000-0000-0000-0000-0000000000a1');
select throws_ok(
  $$ select public.anonymize_deleted_student('00000000-0000-0000-0000-0000000000c1', '9900001') $$,
  '42501', null, 'authenticated tidak bisa memanggil anonymize_deleted_student secara langsung');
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
select is(
  (select count(*) from public.notifications where id = 'notif_new_rep_uji_1'),
  1::bigint,
  'admin otomatis menerima notifikasi laporan baru dari trigger'
);

-- Poin 8: Helper RLS tidak lagi terekspos di schema public
select is(to_regprocedure('public.app_role()'), null, 'public.app_role sudah dihapus dari schema public');
select ok(to_regprocedure('private.app_role()') is not null, 'private.app_role aktif di schema private');
select ok(
  has_function_privilege('authenticated', 'public.complete_student_profile(text,text,text,text)'::regprocedure, 'EXECUTE'),
  'authenticated dapat memanggil complete_student_profile setelah verifikasi OTP'
);

select * from finish();
rollback;
