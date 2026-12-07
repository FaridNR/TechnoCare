// Login menggunakan Email kampus atau NIM/ID tanpa membocorkan email pribadi mahasiswa ke publik.
import { createClient } from "npm:@supabase/supabase-js@2";

const STUDENT_EMAIL_DOMAIN = "@students.universitasmulia.ac.id";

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

  const body = await req.json().catch(() => ({}));
  const rawIdentifier = String(body.identifier ?? "").trim();
  const password = String(body.password ?? "").trim();

  if (!rawIdentifier || !password) {
    return reply({ error: "invalid_credentials", message: "Email/NIM dan password wajib diisi." }, 400);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(supabaseUrl, serviceRoleKey, { auth: { persistSession: false } });
  const publicClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false } });

  let authEmail: string | null = null;
  let profileRole: string | null = null;

  if (rawIdentifier.includes("@")) {
    const cleanEmail = rawIdentifier.toLowerCase();
    if (!cleanEmail.endsWith(STUDENT_EMAIL_DOMAIN)) {
      return reply(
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
    // Cari berdasarkan username (case-insensitive via lowercase) atau NIM.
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
      return reply({ error: "invalid_credentials", message: "Email/NIM atau password salah." }, 401);
    }

    profileRole = profile.role;
    const { data: userData } = await admin.auth.admin.getUserById(profile.id);
    authEmail = userData?.user?.email?.toLowerCase() ?? profile.email?.toLowerCase() ?? null;

    if (!authEmail) {
      return reply({ error: "invalid_credentials", message: "Email/NIM atau password salah." }, 401);
    }

    if (profileRole === "mahasiswa" && !authEmail.endsWith(STUDENT_EMAIL_DOMAIN)) {
      return reply(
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
    const msg = (signInError?.message ?? "").toLowerCase();
    if (msg.includes("email not confirmed")) {
      return reply(
        {
          error: "email_not_confirmed",
          message: "Akun belum diverifikasi. Silakan masukkan kode OTP yang dikirim ke email kampusmu.",
        },
        403,
      );
    }
    return reply({ error: "invalid_credentials", message: "Email/NIM atau password salah." }, 401);
  }

  return reply({
    access_token: signInData.session.access_token,
    refresh_token: signInData.session.refresh_token,
    user_id: signInData.user.id,
  });
});

