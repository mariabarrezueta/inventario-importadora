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

    const { adminClient, user } = await requireAdmin(req);
    const body = await req.json();
    const userId = String(body?.userId ?? "").trim();

    if (!userId) {
      throw new Error("Falta userId");
    }

    if (userId === user.id) {
      throw new Error("No puedes eliminar tu propia cuenta");
    }

    const { data: targetProfile, error: targetError } = await adminClient
      .from("profiles")
      .select("rol,email")
      .eq("user_id", userId)
      .maybeSingle();

    if (targetError) {
      throw new Error(targetError.message);
    }

    if (!targetProfile) {
      throw new Error("Usuario no encontrado");
    }

    if (targetProfile.rol === "admin") {
      const { count, error: countError } = await adminClient
        .from("profiles")
        .select("user_id", { count: "exact", head: true })
        .eq("rol", "admin");

      if (countError) {
        throw new Error(countError.message);
      }

      if ((count ?? 0) <= 1) {
        throw new Error("No puedes eliminar al ultimo administrador");
      }
    }

    const { error } = await adminClient.auth.admin.deleteUser(userId);
    if (error) {
      throw new Error(error.message);
    }

    return new Response(JSON.stringify({ ok: true }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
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
