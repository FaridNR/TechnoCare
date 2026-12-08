-- Paket B:
-- 1. RPC atomik record_auth_attempt() untuk mencegah race condition counter rate limit
--    sekaligus memangkas baris lama (> 24 jam) di auth_login_attempts.
-- 2. Perbaiki anonymize_deleted_student() agar me_too_count ikut berkurang saat pendukung menghapus akun.
-- 3. Tegaskan GRANT EXECUTE eksplisit ke service_role untuk fungsi-fungsi internal.

create or replace function public.record_auth_attempt(
  p_key text,
  p_window_ms bigint,
  p_max_attempts int,
  p_lock_ms bigint
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_now timestamptz := now();
  v_window interval := (p_window_ms || ' milliseconds')::interval;
  v_lock interval := (p_lock_ms || ' milliseconds')::interval;
begin
  -- Bersihkan catatan percobaan kedaluwarsa (> 24 jam) agar tabel tidak membengkak.
  delete from public.auth_login_attempts
  where window_started_at < v_now - interval '24 hours'
    and (locked_until is null or locked_until < v_now);

  insert into public.auth_login_attempts (key, attempts, window_started_at, locked_until)
  values (
    p_key,
    case when p_max_attempts <= 1 then 0 else 1 end,
    v_now,
    case when p_max_attempts <= 1 then v_now + v_lock else null end
  )
  on conflict (key) do update
  set
    attempts = case
      when (case when public.auth_login_attempts.window_started_at < v_now - v_window then 1 else public.auth_login_attempts.attempts + 1 end) >= p_max_attempts
        then 0
      when public.auth_login_attempts.window_started_at < v_now - v_window
        then 1
      else public.auth_login_attempts.attempts + 1
    end,
    window_started_at = case
      when public.auth_login_attempts.window_started_at < v_now - v_window then v_now
      else public.auth_login_attempts.window_started_at
    end,
    locked_until = case
      when (case when public.auth_login_attempts.window_started_at < v_now - v_window then 1 else public.auth_login_attempts.attempts + 1 end) >= p_max_attempts
        then v_now + v_lock
      else null
    end;
end;
$$;

revoke execute on function public.record_auth_attempt(text, bigint, int, bigint) from public, anon, authenticated;
grant execute on function public.record_auth_attempt(text, bigint, int, bigint) to service_role;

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

  -- 3. Hapus NIM dari daftar pendukung laporan lain (sekaligus kurangi me_too_count) dan hapus notifikasi pribadinya.
  if v_nim is not null then
    update public.reports
    set supporter_nims = array_remove(supporter_nims, v_nim),
        me_too_count = greatest(1, me_too_count - 1)
    where v_nim = any (supporter_nims);

    delete from public.notifications
    where recipient_scope = 'nim:' || v_nim;
  end if;
end;
$$;

revoke execute on function public.anonymize_deleted_student(uuid, text) from public, anon, authenticated;
grant execute on function public.anonymize_deleted_student(uuid, text) to service_role;

grant execute on function public.revoke_user_sessions(uuid) to service_role;

