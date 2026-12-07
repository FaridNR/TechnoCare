-- Data awal TechnoCare: 2 akun internal bawaan (Admin & Teknisi), 5 gedung, 8 kategori.
-- Akun mahasiswa mendaftar mandiri lewat aplikasi menggunakan email @students.universitasmulia.ac.id.
-- Aman dijalankan ulang: data yang sudah ada dilewati.
-- Akun internal Admin/Teknisi memakai email <username>@technocare.local (lihat AUTH_EMAIL_DOMAIN di aplikasi).

create extension if not exists pgcrypto with schema extensions;

create or replace function pg_temp.seed_account(
  p_username text,
  p_password text,
  p_role text,
  p_name text,
  p_nim text,
  p_prodi text
) returns void
language plpgsql
as $$
declare
  v_id uuid := gen_random_uuid();
  v_email text := lower(p_username) || '@technocare.local';
begin
  if exists (select 1 from auth.users where email = v_email) then
    return;
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
    v_email, extensions.crypt(p_password, extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"], "managed_by": "admin"}', '{}', now(), now(),
    '', '', '', ''
  );

  insert into auth.identities (
    id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
  ) values (
    gen_random_uuid(), v_id, v_id::text,
    jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
    'email', now(), now(), now()
  );

  insert into public.profiles (id, username, role, name, nim, prodi)
  values (v_id, p_username, p_role, p_name, p_nim, p_prodi);
end;
$$;

-- Ganti password bawaan ini setelah login pertama.
select pg_temp.seed_account('admin', '123456', 'admin', 'Admin Sarpras', null, null);
select pg_temp.seed_account('teknisi1', '123456', 'teknisi', 'Teknisi Sarpras', null, 'Umum & Multi-Bidang');

insert into public.buildings (name, sort_order) values
  ('Gedung Putih', 0),
  ('Gedung Chengho', 1),
  ('Gedung FEB', 2),
  ('Gedung Teknik', 3),
  ('Domain Radio', 4)
on conflict (name) do nothing;

insert into public.categories (id, name, icon, sort_order) values
  ('cat_ac', 'AC & Pendingin Ruangan', 'ac_unit', 0),
  ('cat_net', 'Jaringan Wi-Fi & Internet', 'wifi', 1),
  ('cat_elec', 'Kelistrikan & Lampu', 'lightbulb_outline', 2),
  ('cat_proj', 'Proyektor & Sound System', 'videocam_outlined', 3),
  ('cat_furn', 'Furnitur, Kursi & Meja', 'chair_outlined', 4),
  ('cat_sani', 'Sanitasi & Toilet', 'water_drop_outlined', 5),
  ('cat_bldg', 'Pintu, Jendela & Plafon', 'door_front_door_outlined', 6),
  ('cat_clean', 'Kebersihan & Fasilitas Umum', 'cleaning_services_outlined', 7)
on conflict (id) do nothing;
