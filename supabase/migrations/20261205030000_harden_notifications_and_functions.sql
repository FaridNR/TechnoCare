-- QA-19: Batasi recipient_scope INSERT notifikasi untuk mahasiswa dan cabut hak EXECUTE anon pada fungsi internal.

alter policy "akun terdaftar mengirim notifikasi" on public.notifications
  with check (
    public.is_staff()
    or (
      public.app_role() = 'mahasiswa'
      and recipient_scope in ('admin', 'teknisi', public.my_scope())
    )
  );

revoke execute on function public.app_role() from public, anon;
grant execute on function public.app_role() to authenticated;

revoke execute on function public.is_staff() from public, anon;
grant execute on function public.is_staff() to authenticated;

revoke execute on function public.my_scope() from public, anon;
grant execute on function public.my_scope() to authenticated;

revoke execute on function public.prepare_new_report() from public, anon;
revoke execute on function public.guard_report_update() from public, anon;
revoke execute on function public.guard_profile_update() from public, anon;
revoke execute on function public.handle_new_user() from public, anon;
