import webpush from "npm:web-push@3.6.7";

const URL_ROOT = Deno.env.get("SUPABASE_URL") || "";
const ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
const SUBJECT = "https://simba97mk-jpg.github.io/VUK/";
const LABELS: Record<string, string> = {
  dm: "Нове особисте повідомлення", groups: "Нове повідомлення у групі",
  likes: "Нове вподобання", comments: "Новий коментар або відповідь",
  reposts: "Новий репост", follows: "Нова подія підписки",
  stories: "Нова реакція на сторіс", events: "Нова подія у ВУК",
  test: "Перевірка сповіщень ВУК — усе працює!"
};
function approvedEndpoint(raw: string): boolean {
  try {
    const u = new URL(raw);
    const h = u.hostname;
    return u.protocol === "https:" && !u.username && !u.password && !u.port && !u.hash &&
      (h === "fcm.googleapis.com" || h === "updates.push.services.mozilla.com" ||
       h.endsWith(".push.apple.com") || h.endsWith(".notify.windows.com"));
  } catch { return false; }
}
async function rpc(secret: string, action: string, args: unknown = {}) {
  const r = await fetch(`${URL_ROOT}/rest/v1/rpc/vuk_push_worker_312`, {
    method: "POST", headers: { "Content-Type": "application/json", apikey: ROLE_KEY, Authorization: `Bearer ${ROLE_KEY}` },
    body: JSON.stringify({ p_secret: secret, p_action: action, p_args: args }), signal: AbortSignal.timeout(8000)
  });
  if (!r.ok) throw new Error("Worker authorization or RPC failed");
  return await r.json();
}
async function deliver(item: any, keys: any) {
  let result = "retry";
  if (!approvedEndpoint(item.endpoint) || !LABELS[item.kind]) result = "gone";
  else {
    try {
      const details = webpush.generateRequestDetails({
        endpoint: item.endpoint, keys: { p256dh: item.p256dh, auth: item.auth }
      }, JSON.stringify({ kind: item.kind, title: "ВУК", body: LABELS[item.kind] }), {
        TTL: 900, urgency: item.kind === "dm" || item.kind === "groups" ? "high" : "normal",
        vapidDetails: { subject: SUBJECT, publicKey: keys.public_key, privateKey: keys.private_key },
        contentEncoding: "aes128gcm"
      });
      const reply = await fetch(details.endpoint, { method: details.method, headers: details.headers,
        body: details.body ? new Uint8Array(details.body) : undefined, redirect: "error", signal: AbortSignal.timeout(5000) });
      try { await reply.body?.cancel(); } catch {}
      if (reply.ok) result = "ok";
      else if (reply.status === 404 || reply.status === 410) result = "gone";
      else if (reply.status === 400 || reply.status === 413) result = "drop";
    } catch { /* bounded retry, never log subscription or keys */ }
  }
  return { id: item.id, lease: item.lease, result };
}
Deno.serve(async (req: Request) => {
  const secret = req.headers.get("x-vuk-worker") || "";
  if (req.method !== "POST" || !/^[0-9a-f]{64}$/.test(secret) || !ROLE_KEY || !URL_ROOT) return new Response("Forbidden", {status:403});
  try {
    // First call both authenticates the scheduler and initializes a persistent keypair if needed.
    const proposed = webpush.generateVAPIDKeys();
    const keys = await rpc(secret, "init", {public_key: proposed.publicKey, private_key: proposed.privateKey});
    if (!keys.public_key || !keys.private_key || !keys.run_token) throw new Error("Key initialization failed");
    const jobs = await rpc(keys.run_token,"claim");
    if (!Array.isArray(jobs)) throw new Error("Invalid queue response");
    const results: unknown[] = [];
    for (let i=0; i<jobs.length; i+=8) results.push(...await Promise.all(jobs.slice(i,i+8).map(item=>deliver(item,keys))));
    await rpc(keys.run_token,"finish",{results});
    return Response.json({ok:true,processed:results.length});
  } catch { return Response.json({ok:false},{status:503}); }
});
