// Penghapusan akun mandiri oleh mahasiswa (kepatuhan kebijakan Account Deletion Google Play).
// Hanya mahasiswa yang sedang login yang dapat menghapus akunnya sendiri setelah verifikasi password.
import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function reply(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return reply({ error: "Metode tidak didukung." }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });

  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: authData } = await admin.auth.getUser(jwt);
  const caller = authData?.user;
  if (!caller || !caller.email) {
    return reply({ error: "Sesi login tidak valid." }, 401);
  }

  const { data: profile } = await admin
    .from("profiles")
    .select("role, nim")
    .eq("id", caller.id)
    .maybeSingle();

  if (!profile || profile.role !== "mahasiswa") {
    return reply({ error: "Hanya akun mahasiswa yang dapat dihapus secara mandiri." }, 403);
  }

  const body = await req.json().catch(() => ({}));
  const password = String(body.password ?? "").trim();
  if (!password) {
    return reply({ error: "Password saat ini wajib diisi untuk konfirmasi." }, 400);
  }

  // Verifikasi ulang password mahasiswa sebelum penghapusan permanen.
  const verifier = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false },
  });
  const { error: signInErr } = await verifier.auth.signInWithPassword({
    email: caller.email,
    password,
  });
  if (signInErr) {
    return reply({ error: "Password saat ini salah." }, 401);
  }

  // Anonimkan identitas pelapor di arsip laporan fasilitas kampus agar riwayat perbaikan Sarpras tetap utuh.
  await admin
    .from("reports")
    .update({
      reporter_name: "Pelapor (Akun Dihapus)",
      reporter_nim: "deleted",
    })
    .eq("reporter_id", caller.id);

  // Hapus notifikasi pribadi mahasiswa.
  if (profile.nim) {
    await admin
      .from("notifications")
      .delete()
      .eq("recipient_scope", `nim:${profile.nim}`);
  }

  // Hapus akun di Auth (menghapus baris public.profiles via ON DELETE CASCADE).
  const { error: deleteErr } = await admin.auth.admin.deleteUser(caller.id);
  if (deleteErr) {
    return reply({ error: "Akun gagal dihapus. Silakan coba lagi." }, 500);
  }

  return reply({ ok: true });
});

