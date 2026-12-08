// Mengirim kode OTP verifikasi email kampus untuk pendaftaran mahasiswa (Langkah 1/3).
// Memastikan email belum terdaftar aktif di public.profiles sebelum mengirim OTP,
// dilengkapi server-side rate limiting dan pembatasan CORS/payload.
import { createClient } from "npm:@supabase/supabase-js@2";

const CAMPUS_EMAIL_REGEX = /^[a-z0-9._+-]+@students\.universitasmulia\.ac\.id$/;
const MAX_BODY_BYTES = 16384;
const MAX_EMAIL_LENGTH = 150;
const WINDOW_MS = 10 * 60 * 1000;
const EMAIL_MAX_ATTEMPTS = 5;
const EMAIL_LOCK_MS = 5 * 60 * 1000;
const IP_MAX_ATTEMPTS = 15;
const IP_LOCK_MS = 5 * 60 * 1000;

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

async function recordAttempt(
  admin: AdminClient,
  key: string,
  maxAttempts: number,
  lockMs: number,
): Promise<void> {
  const { error } = await admin.rpc("record_auth_attempt", {
    p_key: key,
    p_window_ms: WINDOW_MS,
    p_max_attempts: maxAttempts,
    p_lock_ms: lockMs,
  });
  if (error) console.error("record_auth_attempt error:", error.message);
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
  const cleanEmail = String(body.email ?? "").trim().toLowerCase();

  if (!cleanEmail || cleanEmail.length > MAX_EMAIL_LENGTH || !CAMPUS_EMAIL_REGEX.test(cleanEmail)) {
    return reply(
      headers,
      {
        error: "invalid_domain",
        message: "Pendaftaran hanya diizinkan menggunakan email kampus @students.universitasmulia.ac.id.",
      },
      400,
    );
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(supabaseUrl, serviceRoleKey, { auth: { persistSession: false } });
  const publicClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false } });

  const emailKey = `signup_otp:${cleanEmail}`;
  const clientIp = getClientIp(req);
  const ipKey = clientIp !== "unknown" ? `signup_ip:${clientIp}` : null;
  const rateKeys = ipKey ? [emailKey, ipKey] : [emailKey];

  const lockedSeconds = await getRemainingLockSeconds(admin, rateKeys);
  if (lockedSeconds > 0) {
    return reply(
      headers,
      {
        error: "rate_limited",
        message: `Terlalu banyak permintaan kode OTP. Coba lagi dalam ${lockedSeconds} detik.`,
        retry_after_seconds: lockedSeconds,
      },
      429,
    );
  }

  // Catat percobaan SEBELUM mengecek profil agar enumerasi email terdaftar tetap terkena rate limit.
  await recordAttempt(admin, emailKey, EMAIL_MAX_ATTEMPTS, EMAIL_LOCK_MS);
  if (ipKey) await recordAttempt(admin, ipKey, IP_MAX_ATTEMPTS, IP_LOCK_MS);

  // Tolak jika email sudah memiliki profil mahasiswa aktif (pakai .eq, bukan .ilike agar bebas wildcard).
  const { data: existingProfile, error: profileError } = await admin
    .from("profiles")
    .select("id")
    .eq("email", cleanEmail)
    .maybeSingle();

  if (profileError) {
    return reply(
      headers,
      {
        error: "server_error",
        message: "Gagal memeriksa status email kampus. Silakan coba lagi.",
      },
      500,
    );
  }

  if (existingProfile) {
    return reply(
      headers,
      {
        error: "already_registered",
        message: "Email kampus ini sudah terdaftar. Silakan masuk melalui tab Login atau gunakan Lupa Password.",
      },
      409,
    );
  }

  const { error: otpError } = await publicClient.auth.signInWithOtp({
    email: cleanEmail,
    options: { shouldCreateUser: true },
  });

  if (otpError) {
    const msg = otpError.message.toLowerCase();
    if (msg.includes("rate limit") || otpError.status === 429) {
      return reply(
        headers,
        {
          error: "rate_limited",
          message: "Terlalu banyak permintaan kirim OTP. Tunggu sebentar lalu coba lagi.",
        },
        429,
      );
    }
    return reply(
      headers,
      { error: "otp_send_failed", message: "Gagal mengirim kode OTP ke email kampus. Silakan coba lagi." },
      400,
    );
  }

  return reply(headers, { ok: true });
});

