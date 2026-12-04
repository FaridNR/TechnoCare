// Pengelolaan akun oleh admin sarpras: buat akun, ganti password, hapus akun.
// Butuh service role key, jadi dijalankan di server, bukan di aplikasi.
import { createClient } from "npm:@supabase/supabase-js@2";

const AUTH_EMAIL_DOMAIN = "technocare.local";
const MIN_PASSWORD_LENGTH = 6;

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

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: authData } = await admin.auth.getUser(jwt);
  const caller = authData?.user;
  if (!caller) return reply({ error: "Sesi login tidak valid." }, 401);

  const { data: callerProfile } = await admin
    .from("profiles").select("role").eq("id", caller.id).maybeSingle();
  if (callerProfile?.role !== "admin") {
    return reply({ error: "Hanya admin sarpras yang boleh mengelola akun." }, 403);
  }

  const body = await req.json().catch(() => ({}));

  switch (body.action) {
    case "create": {
      const username = String(body.username ?? "").trim();
      const password = String(body.password ?? "").trim();
      const role = body.role === "teknisi" ? "teknisi" : "mahasiswa";
      const name = String(body.name ?? "").trim();
      if (!username || !name) return reply({ error: "Nama dan NIM/ID wajib diisi." }, 400);
      if (password.length < MIN_PASSWORD_LENGTH) {
        return reply({ error: `Password minimal ${MIN_PASSWORD_LENGTH} karakter.` }, 400);
      }

      const { data: created, error: createError } = await admin.auth.admin.createUser({
        email: `${username.toLowerCase()}@${AUTH_EMAIL_DOMAIN}`,
        password,
        email_confirm: true,
      });
      if (createError || !created.user) {
        return reply({ error: "NIM/ID sudah terdaftar atau tidak valid." }, 409);
      }

      const { error: profileError } = await admin.from("profiles").insert({
        id: created.user.id,
        username,
        role,
        name,
        nim: role === "mahasiswa" ? username : null,
        prodi: body.prodi ? String(body.prodi).trim() : null,
      });
      if (profileError) {
        await admin.auth.admin.deleteUser(created.user.id);
        return reply({ error: "NIM/ID sudah terdaftar." }, 409);
      }
      return reply({ id: created.user.id });
    }

    case "set_password": {
      const password = String(body.password ?? "").trim();
      if (password.length < MIN_PASSWORD_LENGTH) {
        return reply({ error: `Password minimal ${MIN_PASSWORD_LENGTH} karakter.` }, 400);
      }
      const { error } = await admin.auth.admin.updateUserById(String(body.id), { password });
      if (error) return reply({ error: "Password gagal diganti." }, 400);
      return reply({ ok: true });
    }

    case "delete": {
      const id = String(body.id ?? "");
      if (id === caller.id) return reply({ error: "Akun sendiri tidak bisa dihapus." }, 400);
      const { data: target } = await admin
        .from("profiles").select("role").eq("id", id).maybeSingle();
      if (!target) return reply({ error: "Akun tidak ditemukan." }, 404);
      if (target.role === "admin") return reply({ error: "Akun admin tidak bisa dihapus dari aplikasi." }, 400);
      const { error } = await admin.auth.admin.deleteUser(id);
      if (error) return reply({ error: "Akun gagal dihapus." }, 400);
      return reply({ ok: true });
    }

    default:
      return reply({ error: "Aksi tidak dikenal." }, 400);
  }
});
