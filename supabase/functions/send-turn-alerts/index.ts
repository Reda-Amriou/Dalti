// Dalti — sends FCM push alerts when a line moves.
// Called by a database trigger (pg_net) each time `queues.now_serving` changes.
// Body: { "service_id": "<uuid>" }
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { importPKCS8, SignJWT } from "npm:jose@5";

type Row = {
  ticket_id: string;
  kind: "called" | "soon";
  code: string;
  place: string;
  ahead: number;
  token: string;
  lang: "fr" | "ar" | "en";
};

const TEXTS = {
  fr: {
    soonTitle: "Dalti approche !",
    soonBody: (n: number, p: string) => `${n} personne(s) devant vous à ${p}.`,
    calledTitle: "C'est Dalti !",
    calledBody: (c: string) => `Ticket ${c} : présentez-vous au guichet.`,
  },
  ar: {
    soonTitle: "دورك قريب!",
    soonBody: (n: number, p: string) => `${n} شخص قبلك في ${p}.`,
    calledTitle: "جا دورك!",
    calledBody: (c: string) => `التذكرة ${c}: توجّه إلى الشباك.`,
  },
  en: {
    soonTitle: "Dalti is near!",
    soonBody: (n: number, p: string) => `${n} people ahead of you at ${p}.`,
    calledTitle: "It's Dalti!",
    calledBody: (c: string) => `Ticket ${c}: go to the counter.`,
  },
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

// OAuth access token for FCM HTTP v1, signed with the Firebase service account.
async function googleAccessToken(sa: { client_email: string; private_key: string }) {
  const key = await importPKCS8(sa.private_key, "RS256");
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(sa.client_email)
    .setSubject(sa.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt()
    .setExpirationTime("1h")
    .sign(key);
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(`oauth: ${JSON.stringify(data)}`);
  return data.access_token as string;
}

Deno.serve(async (req) => {
  const { service_id } = await req.json().catch(() => ({}));
  if (!service_id) return json({ error: "service_id required" }, 400);

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const { data, error } = await supabase.rpc("pending_push_alerts", {
    p_service_id: service_id,
    p_threshold: 3,
  });
  if (error) return json({ error: error.message }, 500);
  const rows = (data ?? []) as Row[];
  if (rows.length === 0) return json({ sent: 0 });

  const saRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!saRaw) {
    return json({ sent: 0, pending: rows.length, error: "FIREBASE_SERVICE_ACCOUNT secret not set" });
  }
  const sa = JSON.parse(saRaw);
  const accessToken = await googleAccessToken(sa);

  let sent = 0;
  const done: Record<"called" | "soon", Set<string>> = { called: new Set(), soon: new Set() };
  for (const r of rows) {
    const t = TEXTS[r.lang] ?? TEXTS.fr;
    const title = r.kind === "called" ? t.calledTitle : t.soonTitle;
    const body = r.kind === "called" ? t.calledBody(r.code) : t.soonBody(r.ahead, r.place);
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: r.token,
            notification: { title, body },
            data: {
              kind: r.kind,
              ticket_id: r.ticket_id,
              code: r.code,
              place: r.place,
              ahead: String(r.ahead),
            },
            android: { priority: "high" },
          },
        }),
      },
    );
    if (res.ok) {
      sent++;
      done[r.kind].add(r.ticket_id);
    } else {
      const err = await res.text();
      // Token no longer valid (app uninstalled): forget it.
      if (err.includes("UNREGISTERED") || err.includes("INVALID_ARGUMENT")) {
        await supabase.from("device_tokens").delete().eq("token", r.token);
      }
      console.error("FCM error", res.status, err);
    }
  }
  for (const kind of ["called", "soon"] as const) {
    if (done[kind].size > 0) {
      await supabase.rpc("mark_push_sent", {
        p_ticket_ids: [...done[kind]],
        p_kind: kind,
      });
    }
  }
  return json({ sent, total: rows.length });
});
