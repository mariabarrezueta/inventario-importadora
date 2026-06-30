import { corsHeaders } from "../_shared/cors.ts";
import { requireAdmin } from "../_shared/auth.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    if (req.method !== "POST") {
      return new Response(JSON.stringify({ error: "Metodo no permitido" }), {
        status: 405,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { adminClient } = await requireAdmin(req);
    const body = await req.json();

    const email = String(body?.email ?? "").trim().toLowerCase();
    const password = String(body?.password ?? "");
    const rol = body?.rol === "admin" ? "admin" : "worker";

    if (!email || !password) {
      throw new Error("Email y contrasena son obligatorios");
    }

    const { data, error } = await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { rol },
      app_metadata: { rol },
    });

    if (error || !data.user) {
      throw new Error(error?.message || "No se pudo crear el usuario");
    }

    const { error: profileError } = await adminClient.from("profiles").upsert(
      {
        user_id: data.user.id,
        email,
        rol,
      },
      { onConflict: "user_id" },
    );

    if (profileError) {
      throw new Error(profileError.message);
    }

    return new Response(
      JSON.stringify({
        ok: true,
        user: {
          id: data.user.id,
          email,
          rol,
        },
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({
        error: error instanceof Error ? error.message : "Error interno",
      }),
      {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
