import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const authorization = req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return json({ error: "Authentication required" }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return json({ error: "Server configuration is incomplete" }, 500);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const token = authorization.slice("Bearer ".length);
  const { data: authData, error: authError } = await adminClient.auth.getUser(token);
  if (authError || !authData.user) return json({ error: "Invalid session" }, 401);

  const { data: adminRole, error: roleError } = await adminClient
    .from("user_roles")
    .select("role")
    .eq("user_id", authData.user.id)
    .eq("role", "admin")
    .maybeSingle();

  if (roleError) return json({ error: "Unable to verify administrator role" }, 500);
  if (!adminRole) return json({ error: "Administrator permission required" }, 403);

  let body: { email?: string; password?: string; display_name?: string; username?: string; role?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  const email = body.email?.trim().toLowerCase();
  const password = body.password;
  const displayName = body.display_name?.trim() ?? "";
  const username = body.username?.trim().toLowerCase() ?? "";
  const role = body.role ?? "user";

  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return json({ error: "A valid email address is required" }, 400);
  }
  if (!/^@[a-z][a-z0-9_]{2,29}$/.test(username)) {
    return json({ error: "Username must start with @ and contain 3-30 lowercase letters, numbers, or underscores" }, 400);
  }
  if (!password || password.length < 12) {
    return json({ error: "Password must contain at least 12 characters" }, 400);
  }
  if (role !== "user" && role !== "admin") {
    return json({ error: "Role must be user or admin" }, 400);
  }

  const { data: created, error: createError } = await adminClient.auth.admin.createUser({
    email,
    password,
    email_confirm: false,
    user_metadata: { username, ...(displayName ? { name: displayName } : {}) },
  });

  if (createError || !created.user) {
    return json({ error: createError?.message ?? "Unable to create account" }, 400);
  }

  if (role === "admin") {
    const { error: grantError } = await adminClient.from("user_roles").insert({
      user_id: created.user.id,
      role: "admin",
      created_by: authData.user.id,
    });

    if (grantError) {
      await adminClient.auth.admin.deleteUser(created.user.id);
      return json({ error: "Account creation was rolled back because admin access could not be granted" }, 500);
    }
  }

  return json({
    user: { id: created.user.id, email: created.user.email },
    role,
    username,
    email_confirmation_required: true,
  }, 201);
});
