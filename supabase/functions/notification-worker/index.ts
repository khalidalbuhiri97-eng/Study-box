import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SignJWT, importPKCS8 } from "https://esm.sh/jose@5.9.6";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info, x-worker-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

async function getFcmAccessToken(account: Record<string, string>) {
  const key = await importPKCS8(account.private_key.replace(/\\n/g, "\n"), "RS256");
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(account.client_email)
    .setSubject(account.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt()
    .setExpirationTime("1h")
    .sign(key);

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const result = await response.json();
  if (!response.ok || !result.access_token) {
    throw new Error("Unable to obtain Firebase access token");
  }
  return result.access_token as string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
  const workerSecret = Deno.env.get("NOTIFICATION_WORKER_SECRET");
  if (!workerSecret || req.headers.get("x-worker-secret") !== workerSecret) {
    return json({ error: "Unauthorized worker request" }, 401);
  }

  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const rawAccount = Deno.env.get("FCM_SERVICE_ACCOUNT_JSON");
  if (!url || !serviceKey || !rawAccount) {
    return json({ error: "Notification service is not configured. Add FCM_SERVICE_ACCOUNT_JSON." }, 503);
  }

  let account: Record<string, string>;
  try {
    account = JSON.parse(rawAccount);
    if (!account.project_id || !account.client_email || !account.private_key) throw new Error();
  } catch {
    return json({ error: "FCM service account JSON is invalid" }, 503);
  }

  const admin = createClient(url, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  let accessToken: string;
  try {
    accessToken = await getFcmAccessToken(account);
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "FCM authentication failed" }, 502);
  }

  await admin.from("notification_deliveries").update({ status: "queued", locked_at: null })
    .eq("status", "processing")
    .lt("locked_at", new Date(Date.now() - 5 * 60_000).toISOString());

  const { data: queued, error: queueError } = await admin
    .from("notification_deliveries")
    .select("id, alert_id, user_id, attempt_count")
    .lte("next_attempt_at", new Date().toISOString())
    .eq("channel", "push")
    .eq("status", "queued")
    .order("created_at", { ascending: true })
    .limit(100);

  if (queueError) return json({ error: "Unable to load notification queue" }, 500);

  let sent = 0;
  let failed = 0;
  let deferred = 0;

  for (const item of queued ?? []) {
    if (!item.alert_id) {
      await admin.from("notification_deliveries").update({
        status: "failed", locked_at: null, last_error: "Missing alert reference",
      }).eq("id", item.id);
      failed++;
      continue;
    }

    const { data: alert } = await admin
      .from("alerts")
      .select("id,user_id,title,body,trigger_at,status")
      .eq("id", item.alert_id)
      .maybeSingle();

    if (!alert || alert.status !== "pending") {
      await admin.from("notification_deliveries").update({
        status: "failed", locked_at: null, last_error: "Alert is missing or no longer pending",
      }).eq("id", item.id).eq("status", "queued");
      failed++;
      continue;
    }
    if (new Date(alert.trigger_at).getTime() > Date.now()) {
      deferred++;
      continue;
    }

    const { data: claim } = await admin
      .from("notification_deliveries")
      .update({ status: "processing", locked_at: new Date().toISOString(), attempt_count: (item.attempt_count ?? 0) + 1 })
      .eq("id", item.id)
      .eq("status", "queued")
      .select("id")
      .maybeSingle();
    if (!claim) continue;

    const { data: tokens, error: tokenError } = await admin
      .from("device_tokens")
      .select("id,token")
      .eq("user_id", alert.user_id)
      .eq("platform", "android")
      .is("revoked_at", null);

    if (tokenError || !tokens?.length) {
      const reason = tokenError ? "Unable to load device tokens" : "No active device token registered";
      await admin.from("notification_deliveries").update({
        status: "failed", locked_at: null, last_error: reason,
      }).eq("id", item.id);
      await admin.from("alerts").update({ status: "failed" }).eq("id", alert.id);
      failed++;
      continue;
    }

    let delivered = 0;
    let transientFailure = false;
    const errors: string[] = [];
    for (const device of tokens) {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            "Authorization": `Bearer ${accessToken}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              token: device.token,
              notification: {
                title: alert.title,
                body: alert.body ?? "",
              },
              data: {
                alert_id: alert.id,
                related_type: "",
              },
              android: { priority: "high" },
            },
          }),
        },
      );
      if (response.ok) {
        delivered++;
      } else {
        const details = await response.text();
        errors.push(details.slice(0, 300));
        if (response.status === 429 || response.status >= 500) transientFailure = true;
        if (response.status === 404) {
          await admin.from("device_tokens").update({ revoked_at: new Date().toISOString() })
            .eq("id", device.id);
        }
      }
    }

    if (delivered > 0) {
      await admin.from("notification_deliveries").update({
        status: "sent", locked_at: null, delivered_at: new Date().toISOString(), last_error: null,
      }).eq("id", item.id);
      await admin.from("alerts").update({ status: "sent" }).eq("id", alert.id);
      sent++;
    } else if (transientFailure && (item.attempt_count ?? 0) + 1 < 5) {
      const delayMinutes = Math.min(30, 2 ** ((item.attempt_count ?? 0) + 1));
      await admin.from("notification_deliveries").update({
        status: "queued", locked_at: null,
        next_attempt_at: new Date(Date.now() + delayMinutes * 60_000).toISOString(),
        last_error: errors.join("; ").slice(0, 2000) || "Temporary FCM failure",
      }).eq("id", item.id);
      deferred++;
    } else {
      await admin.from("notification_deliveries").update({
        status: "failed", locked_at: null, last_error: errors.join("; ").slice(0, 2000) || "FCM delivery failed",
      }).eq("id", item.id);
      await admin.from("alerts").update({ status: "failed" }).eq("id", alert.id);
      failed++;
    }
  }

  return json({ processed: sent + failed, sent, failed, deferred });
});
