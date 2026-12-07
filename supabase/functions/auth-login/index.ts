// Login menggunakan Email kampus atau NIM/ID tanpa membocorkan email pribadi mahasiswa ke publik.
// Dilengkapi server-side rate limiting (per identifier & IP), pembatasan CORS/payload, dan mitigasi timing enumeration.
import { createClient } from "npm:@supabase/supabase-js@2";

const STUDENT_EMAIL_DOMAIN = "@students.universitasmulia.ac.id";
const WINDOW_MS = 5 * 60 * 1000;
const ID_MAX_ATTEMPTS = 5;
const ID_LOCK_MS = 60 * 1000;
const IP_MAX_ATTEMPTS = 20;
const IP_LOCK_MS = 5 * 60 * 1000;
const MAX_BODY_BYTES = 16384;
const MAX_IDENTIFIER_LENGTH = 150;
const MAX_PASSWORD_LENGTH = 128;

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

function getClientIp(req: Request): string {
  const cfIp = req.headers.get("cf-connecting-ip")?.trim();
  if (cfIp) return cfIp;
  const xff = req.headers.get("x-forwarded-for");
  if (xff) {
    const first = xff.split(",")[0]?.trim();
    if (first) return first;
  }
  return "unknown";
}

type AdminClient = ReturnType<typeof createClient>;

async function getRemainingLockSeconds(admin: AdminClient, keys: string[]): Promise<number> {
  if (keys.length === 0) return 0;
  const { data } = await admin
    .from("auth_login_attempts")
    .select("key, locked_until")
    .in("key", keys);

  const now = Date.now();
  let maxRemainingMs = 0;
  for (const row of data ?? []) {
    if (row.locked_until) {
      const diff = new Date(row.locked_until as string).getTime() - now;
      if (diff > maxRemainingMs) maxRemainingMs = diff;
    }
  }
  return maxRemainingMs > 0 ? Math.ceil(maxRemainingMs / 1000) : 0;
}

async function recordFailure(
  admin: AdminClient,
  key: string,
  maxAttempts: number,
  lockMs: number,
): Promise<void> {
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
  const lockedUntil = nextAttempts >= maxAttempts
    ? new Date(now.getTime() + lockMs).toISOString()
    : null;

  await admin.from("auth_login_attempts").upsert({
    key,
    attempts: nextAttempts >= maxAttempts ? 0 : nextAttempts,
    window_started_at: nextWindowStart.toISOString(),
    locked_until: lockedUntil,
  });
}

Deno.serve(async (req) => {
  const headers = getCorsHeaders(req);
  if (!headers) {
    return new Response(JSON.stringify({ error: "forbidden_origin", message: "Origin tidak diizinkan." }), {
      status: 403,
      headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
    });
  }
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return reply(headers, { error: "method_not_allowed", message: "Metode tidak didukung." }, 405);

  const contentLength = Number(req.headers.get("content-length") ?? "0");
  if (Number.isFinite(contentLength) && contentLength > MAX_BODY_BYTES) {
    return reply(headers, { error: "payload_too_large", message: "Ukuran payload terlalu besar." }, 413);
  }

  const body = await req.json().catch(() => ({}));
  const rawIdentifier = String(body.identifier ?? "").trim();
  const password = typeof body.password === "string" ? body.password : "";

  if (
    !rawIdentifier ||
    rawIdentifier.length > MAX_IDENTIFIER_LENGTH ||
    password.trim().length === 0 ||
    password.length > MAX_PASSWORD_LENGTH
  ) {
    return reply(headers, { error: "invalid_credentials", message: "Email/NIM dan password wajib diisi dengan format valid." }, 400);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(supabaseUrl, serviceRoleKey, { auth: { persistSession: false } });
  const publicClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false } });

  const idKey = `id:${rawIdentifier.toLowerCase()}`;
  const clientIp = getClientIp(req);
  const ipKey = clientIp !== "unknown" ? `ip:${clientIp}` : null;
  const rateKeys = ipKey ? [idKey, ipKey] : [idKey];

  const lockedSeconds = await getRemainingLockSeconds(admin, rateKeys);
  if (lockedSeconds > 0) {
    return reply(
      headers,
      {
        error: "rate_limited",
        message: `Terlalu banyak percobaan gagal. Coba lagi dalam ${lockedSeconds} detik.`,
        retry_after_seconds: lockedSeconds,
      },
      429,
    );
  }

  const markFailedLogin = async () => {
    await recordFailure(admin, idKey, ID_MAX_ATTEMPTS, ID_LOCK_MS);
    if (ipKey) await recordFailure(admin, ipKey, IP_MAX_ATTEMPTS, IP_LOCK_MS);
  };

  let authEmail: string | null = null;
  let profileRole: string | null = null;

  if (rawIdentifier.includes("@")) {
    const cleanEmail = rawIdentifier.toLowerCase();
    if (!cleanEmail.endsWith(STUDENT_EMAIL_DOMAIN)) {
      return reply(
        headers,
        {
          error: "invalid_domain",
          message: `Login dengan email hanya diizinkan untuk akun ${STUDENT_EMAIL_DOMAIN}.`,
        },
        403,
      );
    }
    authEmail = cleanEmail;
  } else {
    const cleanKey = rawIdentifier.toLowerCase();
    let { data: profile } = await admin
      .from("profiles")
      .select("id, role, email")
      .eq("username", cleanKey)
      .maybeSingle();

    if (!profile && cleanKey !== rawIdentifier) {
      const exactUser = await admin
        .from("profiles")
        .select("id, role, email")
        .eq("username", rawIdentifier)
        .maybeSingle();
      profile = exactUser.data;
    }

    if (!profile) {
      const byNim = await admin
        .from("profiles")
        .select("id, role, email")
        .eq("nim", rawIdentifier)
        .maybeSingle();
      profile = byNim.data;
    }

    if (!profile) {
      await publicClient.auth.signInWithPassword({
        email: "nonexistent-user@technocare.local",
        password,
      });
      await markFailedLogin();
      return reply(headers, { error: "invalid_credentials", message: "Email/NIM atau password salah." }, 401);
    }

    profileRole = profile.role;
    const { data: userData } = await admin.auth.admin.getUserById(profile.id);
    authEmail = userData?.user?.email?.toLowerCase() ?? profile.email?.toLowerCase() ?? null;

    if (!authEmail) {
      await markFailedLogin();
      return reply(headers, { error: "invalid_credentials", message: "Email/NIM atau password salah." }, 401);
    }

    if (profileRole === "mahasiswa" && !authEmail.endsWith(STUDENT_EMAIL_DOMAIN)) {
      return reply(
        headers,
        {
          error: "invalid_domain",
          message: `Akun mahasiswa wajib menggunakan email ${STUDENT_EMAIL_DOMAIN}.`,
        },
        403,
      );
    }
  }

  const { data: signInData, error: signInError } = await publicClient.auth.signInWithPassword({
    email: authEmail,
    password,
  });

  if (signInError || !signInData.session || !signInData.user) {
    await markFailedLogin();
    const msg = (signInError?.message ?? "").toLowerCase();
    if (msg.includes("email not confirmed")) {
      return reply(
        headers,
        {
          error: "email_not_confirmed",
          message: "Akun belum diverifikasi. Silakan masukkan kode OTP yang dikirim ke email kampusmu.",
        },
        403,
      );
    }
    return reply(headers, { error: "invalid_credentials", message: "Email/NIM atau password salah." }, 401);
  }

  await admin.from("auth_login_attempts").delete().eq("key", idKey);

  return reply(headers, {
    access_token: signInData.session.access_token,
    refresh_token: signInData.session.refresh_token,
    user_id: signInData.user.id,
  });
});
