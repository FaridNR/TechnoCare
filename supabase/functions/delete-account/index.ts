// Penghapusan akun mandiri oleh mahasiswa (kepatuhan kebijakan Account Deletion Google Play).
// Hanya mahasiswa yang sedang login yang dapat menghapus akunnya sendiri setelah verifikasi password.
import { createClient } from "npm:@supabase/supabase-js@2";

const PHOTO_BUCKET = "report-photos";
const MAX_BODY_BYTES = 16384;
const MAX_PASSWORD_LENGTH = 128;
const WINDOW_MS = 5 * 60 * 1000;
const DEL_MAX_ATTEMPTS = 5;
const DEL_LOCK_MS = 5 * 60 * 1000;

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

type AdminClient = ReturnType<typeof createClient>;

async function getRemainingLockSeconds(admin: AdminClient, key: string): Promise<number> {
  const { data } = await admin
    .from("auth_login_attempts")
    .select("locked_until")
    .eq("key", key)
    .maybeSingle();
  if (!data?.locked_until) return 0;
  const diff = new Date(data.locked_until as string).getTime() - Date.now();
  return diff > 0 ? Math.ceil(diff / 1000) : 0;
}

async function recordDeleteFailure(admin: AdminClient, key: string): Promise<void> {
  const now = new Date();
  const { data: existing } = await admin
    .from("auth_login_attempts")
    .select("attempts, window_started_at")
    .eq("key", key)
    .maybeSingle();

  const windowStart = existing?.window_started_at
    ? new Date(existing.window_started_at as string)
    : now;
  const expired = now.getTime() - windowStart.getTime() > WINDOW_MS;
  const nextAttempts = expired ? 1 : Number(existing?.attempts ?? 0) + 1;
  const nextWindowStart = expired ? now : windowStart;
  const lockedUntil = nextAttempts >= DEL_MAX_ATTEMPTS
    ? new Date(now.getTime() + DEL_LOCK_MS).toISOString()
    : null;

  await admin.from("auth_login_attempts").upsert({
    key,
    attempts: nextAttempts >= DEL_MAX_ATTEMPTS ? 0 : nextAttempts,
    window_started_at: nextWindowStart.toISOString(),
    locked_until: lockedUntil,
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
  if (!jwt) {
    return reply(headers, { error: "Sesi login tidak valid." }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });

  const { data: authData } = await admin.auth.getUser(jwt);
  const caller = authData?.user;
  if (!caller || !caller.email) {
    return reply(headers, { error: "Sesi login tidak valid." }, 401);
  }

  const { data: profile } = await admin
    .from("profiles")
    .select("role, nim")
    .eq("id", caller.id)
    .maybeSingle();

  if (!profile || profile.role !== "mahasiswa") {
    return reply(headers, { error: "Hanya akun mahasiswa yang dapat dihapus secara mandiri." }, 403);
  }

  const rateKey = `del:${caller.id}`;
  const lockedSeconds = await getRemainingLockSeconds(admin, rateKey);
  if (lockedSeconds > 0) {
    return reply(
      headers,
      { error: `Terlalu banyak percobaan password salah. Coba lagi dalam ${lockedSeconds} detik.` },
      429,
    );
  }

  const body = await req.json().catch(() => ({}));
  const password = typeof body.password === "string" ? body.password : "";
  if (password.trim().length === 0 || password.length > MAX_PASSWORD_LENGTH) {
    return reply(headers, { error: "Password saat ini wajib diisi untuk konfirmasi." }, 400);
  }

  const verifier = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false },
  });
  const { error: signInErr } = await verifier.auth.signInWithPassword({
    email: caller.email,
    password,
  });
  if (signInErr) {
    await recordDeleteFailure(admin, rateKey);
    return reply(headers, { error: "Password saat ini salah." }, 401);
  }

  await admin.from("auth_login_attempts").delete().eq("key", rateKey);

  const { data: userReports } = await admin
    .from("reports")
    .select("photos, proof_photos")
    .eq("reporter_id", caller.id);
  const referencedUrls = new Set<string>();
  for (const row of userReports ?? []) {
    for (const url of (row.photos as string[] | null) ?? []) referencedUrls.add(url);
    for (const url of (row.proof_photos as string[] | null) ?? []) referencedUrls.add(url);
  }

  const { error: anonErr } = await admin.rpc("anonymize_deleted_student", {
    p_user_id: caller.id,
    p_nim: profile.nim ?? "",
  });
  if (anonErr) {
    return reply(headers, { error: "Gagal membersihkan data akun. Silakan coba lagi." }, 500);
  }

  const { data: storedFiles } = await admin.storage.from(PHOTO_BUCKET).list(caller.id, { limit: 1000 });
  if (storedFiles && storedFiles.length > 0) {
    const orphanPaths: string[] = [];
    for (const file of storedFiles) {
      if (!file.name) continue;
      const objectPath = `${caller.id}/${file.name}`;
      const isReferenced = Array.from(referencedUrls).some((url) => url.endsWith(`/${objectPath}`));
      if (!isReferenced) orphanPaths.push(objectPath);
    }
    if (orphanPaths.length > 0) {
      await admin.storage.from(PHOTO_BUCKET).remove(orphanPaths);
    }
  }

  await admin.rpc("revoke_user_sessions", { p_user_id: caller.id });
  await admin.auth.admin.signOut(jwt, "global").catch(() => {});

  const { error: deleteErr } = await admin.auth.admin.deleteUser(caller.id);
  if (deleteErr) {
    return reply(headers, { error: "Akun gagal dihapus. Silakan coba lagi." }, 500);
  }

  return reply(headers, { ok: true });
});
