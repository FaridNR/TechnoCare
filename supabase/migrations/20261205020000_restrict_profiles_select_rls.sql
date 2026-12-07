-- Membatasi pembacaan tabel public.profiles agar mahasiswa hanya dapat melihat profil miliknya sendiri,
-- mencegah paparan PII (nomor telepon & email kampus) mahasiswa lain via PostgREST.

drop policy if exists "profil terbaca oleh akun terdaftar" on public.profiles;
create policy "profil terbaca oleh petugas atau pemilik sendiri" on public.profiles
  for select to authenticated
  using (public.is_staff() or id = auth.uid());

