// Pengelolaan akun teknisi oleh admin sarpras: buat akun, ganti password, hapus akun.
// Akun mahasiswa mendaftar mandiri (read-only bagi admin), sehingga semua mutasi dibatasi hanya untuk role 'teknisi'.
import { createClient } from "npm:@supabase/supabase-js@2";

const AUTH_EMAIL_DOMAIN = "technocare.local";
const MIN_PASSWORD_LENGTH = 8;
const MAX_PASSWORD_LENGTH = 128;
const MAX_BODY_BYTES = 16384;
const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const STATIC_ALLOWED_ORIGINS = new Set<string>([
  "https://faridnr.github.io",
  ...(Deno.env.get("ALLOWED_ORIGINS") ?? "")
    .split(",")
    .map((o) => o.trim())
    .filter(Boolean),
]);
const DEV_LOCALHOST_ORIGIN = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

function getCorsHeaders(req: Request): Record<string, string> | null {
  const origin = req.headers.get("Origin");
  const base: Record<string, string> = {
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
  };
  if (!origin) return base;
  if (STATIC_ALLOWED_ORIGINS.has(origin) || DEV_LOCALHOST_ORIGIN.test(origin)) {
    return { ...base, "Access-Control-Allow-Origin": origin, "Vary": "Origin" };
  }
  return null;
}

function reply(headers: Record<string, string>, body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...headers, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  const headers = getCorsHeaders(req);
  if (!headers) {
    return new Response(JSON.stringify({ error: "Origin tidak diizinkan." }), {
      status: 403,
      headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
    });
  }
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return reply(headers, { error: "Metode tidak didukung." }, 405);

  const contentLength = Number(req.headers.get("content-length") ?? "0");
  if (Number.isFinite(contentLength) && contentLength > MAX_BODY_BYTES) {
    return reply(headers, { error: "Ukuran payload terlalu besar." }, 413);
  }

  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "").trim();
  if (!jwt) return reply(headers, { error: "Sesi login tidak valid." }, 401);

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const { data: authData } = await admin.auth.getUser(jwt);
  const caller = authData?.user;
  if (!caller) return reply(headers, { error: "Sesi login tidak valid." }, 401);

  const { data: callerProfile } = await admin
    .from("profiles").select("role").eq("id", caller.id).maybeSingle();
  if (callerProfile?.role !== "admin") {
    return reply(headers, { error: "Hanya admin sarpras yang boleh mengelola akun teknisi." }, 403);
  }

  const body = await req.json().catch(() => ({}));

  switch (body.action) {
    case "create": {
      if (body.role !== "teknisi") {
        return reply(headers, { error: "Admin hanya dapat menambahkan akun teknisi. Mahasiswa mendaftar sendiri di aplikasi." }, 403);
      }

      const username = String(body.username ?? "").trim().toLowerCase();
      const password = typeof body.password === "string" ? body.password : "";
      const name = String(body.name ?? "").trim();
      const prodi = body.prodi ? String(body.prodi).trim() : null;

      if (!username || !name) return reply(headers, { error: "Nama dan username teknisi wajib diisi." }, 400);
      if (name.length > 100) return reply(headers, { error: "Nama teknisi maksimal 100 karakter." }, 400);
      if (prodi && prodi.length > 100) return reply(headers, { error: "Bidang keahlian maksimal 100 karakter." }, 400);
      if (!/^[a-z0-9._-]{3,32}$/.test(username)) {
        return reply(headers, { error: "Username teknisi hanya boleh huruf kecil, angka, titik, underscore, atau tanda hubung (3-32 karakter)." }, 400);
      }
      if (password.trim().length < MIN_PASSWORD_LENGTH || password.length > MAX_PASSWORD_LENGTH) {
        return reply(headers, { error: `Password harus ${MIN_PASSWORD_LENGTH}-${MAX_PASSWORD_LENGTH} karakter.` }, 400);
      }

      const { data: created, error: createError } = await admin.auth.admin.createUser({
        email: `${username}@${AUTH_EMAIL_DOMAIN}`,
        password,
        email_confirm: true,
        app_metadata: { managed_by: "admin" },
      });
      if (createError || !created.user) {
        return reply(headers, { error: "Username teknisi sudah terdaftar atau tidak valid." }, 409);
      }

      const { error: profileError } = await admin.from("profiles").insert({
        id: created.user.id,
        username,
        role: "teknisi",
        name,
        nim: null,
        prodi,
      });
      if (profileError) {
        await admin.auth.admin.deleteUser(created.user.id);
        return reply(headers, { error: "Username teknisi sudah terdaftar." }, 409);
      }
      return reply(headers, { id: created.user.id });
    }

    case "set_password": {
      const id = String(body.id ?? "").trim();
      const password = typeof body.password === "string" ? body.password : "";
      if (!UUID_REGEX.test(id)) {
        return reply(headers, { error: "ID akun tidak valid." }, 400);
      }
      if (password.trim().length < MIN_PASSWORD_LENGTH || password.length > MAX_PASSWORD_LENGTH) {
        return reply(headers, { error: `Password harus ${MIN_PASSWORD_LENGTH}-${MAX_PASSWORD_LENGTH} karakter.` }, 400);
      }
      const { data: target } = await admin
        .from("profiles").select("role").eq("id", id).maybeSingle();
      if (!target) return reply(headers, { error: "Akun tidak ditemukan." }, 404);
      if (target.role !== "teknisi") {
        return reply(headers, { error: "Admin hanya dapat mengganti password akun teknisi." }, 403);
      }
      const { error } = await admin.auth.admin.updateUserById(id, { password });
      if (error) return reply(headers, { error: "Password gagal diganti." }, 400);
      // Cabut seluruh sesi & refresh token lama milik teknisi agar password baru langsung berlaku.
      const { error: revokeErr } = await admin.rpc("revoke_user_sessions", { p_user_id: id });
      if (revokeErr) console.error("revoke_user_sessions error:", revokeErr.message);
      return reply(headers, { ok: true });
    }

    case "delete": {
      const id = String(body.id ?? "").trim();
      if (!UUID_REGEX.test(id)) {
        return reply(headers, { error: "ID akun tidak valid." }, 400);
      }
      if (id === caller.id) return reply(headers, { error: "Akun sendiri tidak bisa dihapus." }, 400);
      const { data: target } = await admin
        .from("profiles").select("role").eq("id", id).maybeSingle();
      if (!target) return reply(headers, { error: "Akun tidak ditemukan." }, 404);
      if (target.role !== "teknisi") {
        return reply(headers, { error: "Admin hanya dapat menghapus akun teknisi." }, 403);
      }
      const { error: revokeErr } = await admin.rpc("revoke_user_sessions", { p_user_id: id });
      if (revokeErr) console.error("revoke_user_sessions error:", revokeErr.message);
      const { error } = await admin.auth.admin.deleteUser(id);
      if (error) return reply(headers, { error: "Akun gagal dihapus." }, 400);
      return reply(headers, { ok: true });
    }

    default:
      return reply(headers, { error: "Aksi tidak dikenal." }, 400);
  }
});
