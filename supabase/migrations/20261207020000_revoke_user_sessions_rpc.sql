-- Helper internal (khusus service_role / Edge Function) untuk mencabut seluruh sesi aktif
-- dan refresh token seorang user (misalnya saat admin mengganti password atau menghapus akun teknisi).

create or replace function public.revoke_user_sessions(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update auth.refresh_tokens
  set revoked = true
  where user_id = p_user_id::text
    and coalesce(revoked, false) = false;

  delete from auth.sessions
  where user_id = p_user_id;
end;
$$;

revoke execute on function public.revoke_user_sessions(uuid) from public, anon, authenticated;

