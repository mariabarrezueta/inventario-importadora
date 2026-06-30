import { createClient } from "npm:@supabase/supabase-js@2";

function readJsonEnv(name: string): Record<string, string> {
  const raw = Deno.env.get(name);
  if (!raw) return {};

  try {
    return JSON.parse(raw) as Record<string, string>;
  } catch {
    return {};
  }
}

function getProjectUrl() {
  const value = Deno.env.get("SUPABASE_URL");
  if (!value) throw new Error("Falta SUPABASE_URL");
  return value;
}

function getAnonKey() {
  const legacy = Deno.env.get("SUPABASE_ANON_KEY");
  if (legacy) return legacy;

  const keys = readJsonEnv("SUPABASE_PUBLISHABLE_KEYS");
  const fallback = keys.default;
  if (!fallback) throw new Error("Falta SUPABASE_ANON_KEY o SUPABASE_PUBLISHABLE_KEYS");
  return fallback;
}

function getServiceRoleKey() {
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (legacy) return legacy;

  const keys = readJsonEnv("SUPABASE_SECRET_KEYS");
  const fallback = keys.default;
  if (!fallback) throw new Error("Falta SUPABASE_SERVICE_ROLE_KEY o SUPABASE_SECRET_KEYS");
  return fallback;
}

export function createUserClient(req: Request) {
  const authorization = req.headers.get("Authorization") ?? "";

  return createClient(getProjectUrl(), getAnonKey(), {
    global: {
      headers: {
        Authorization: authorization,
      },
    },
  });
}

export function createAdminClient() {
  return createClient(getProjectUrl(), getServiceRoleKey());
}

export async function requireAdmin(req: Request) {
  const userClient = createUserClient(req);
  const adminClient = createAdminClient();

  const {
    data: { user },
    error: userError,
  } = await userClient.auth.getUser();

  if (userError || !user) {
    throw new Error("No autenticado");
  }

  const { data: profile, error: profileError } = await userClient
    .from("profiles")
    .select("rol,email")
    .eq("user_id", user.id)
    .single();

  if (profileError || !profile || profile.rol !== "admin") {
    throw new Error("Solo administradores");
  }

  return {
    user,
    profile,
    userClient,
    adminClient,
  };
}
