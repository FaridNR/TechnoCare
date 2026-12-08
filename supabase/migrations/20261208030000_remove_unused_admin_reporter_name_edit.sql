-- Paket C: Hapus izin tulis 'reporter_name' pada v_admin_editable di guard_report_update()
-- karena Admin bersikap read-only terhadap profil mahasiswa dan syncReporterName sudah dihapus.

create or replace function public.guard_report_update()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_role text;
  v_student_editable text[] := array['status', 'is_student_confirmed', 'resolved_at', 'rating', 'rating_comment', 'updated_at'];
  v_tech_editable text[] := array['status', 'assigned_technician', 'proof_photos', 'is_student_confirmed', 'resolved_at', 'updated_at'];
  v_admin_editable text[] := array['status', 'proof_photos', 'is_student_confirmed', 'resolved_at', 'updated_at', 'building', 'category_name'];
begin
  if current_user <> 'authenticated' then
    return new;
  end if;

  v_role := private.app_role();

  if v_role = 'mahasiswa' then
    if old.reporter_id is distinct from auth.uid() then
      raise exception 'Mahasiswa hanya dapat mengubah laporannya sendiri'
        using errcode = '42501';
    end if;

    if (to_jsonb(new) - v_student_editable) <> (to_jsonb(old) - v_student_editable) then
      raise exception 'Kolom laporan ini hanya bisa diubah petugas sarpras'
        using errcode = '42501';
    end if;

    if old.is_student_confirmed then
      if new.status <> old.status
         or new.is_student_confirmed <> true
         or new.resolved_at is distinct from old.resolved_at then
        raise exception 'Laporan yang sudah dikonfirmasi selesai tidak dapat diubah statusnya'
          using errcode = '42501';
      end if;
      return new;
    end if;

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

    if old.assigned_technician is not null
       and trim(old.assigned_technician) <> ''
       and new.assigned_technician is distinct from old.assigned_technician then
      raise exception 'Nama teknisi yang mengerjakan sudah terkunci dan tidak dapat diubah'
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

