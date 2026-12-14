// Schickt nur ein "Klingeln" ohne Inhalt an das Gerät des Empfängers.
const URL_DB = Deno.env.get("SUPABASE_URL")!;
const KEYS = Deno.env.get("SUPABASE_SECRET_KEYS");
const SECRET = KEYS ? JSON.parse(KEYS).default : Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "content-type, apikey, authorization",
};
const HOSTS = /(^|\.)(fcm\.googleapis\.com|push\.apple\.com|push\.services\.mozilla\.com|notify\.windows\.com)$/;
const b64url = (d: ArrayBuffer | string) =>
  btoa(typeof d === "string" ? d : String.fromCharCode(...new Uint8Array(d)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function db(name: string, args: unknown) {
  const headers: Record<string, string> = { apikey: SECRET, "Content-Type": "application/json" };
  if (SECRET.startsWith("eyJ")) headers.Authorization = "Bearer " + SECRET;
  const r = await fetch(URL_DB + "/rest/v1/rpc/" + name, { method: "POST", headers, body: JSON.stringify(args) });
  if (!r.ok) throw new Error(name + " " + r.status + " " + await r.text());
  const t = await r.text();
  return t ? JSON.parse(t) : null;
}

// Der Sendeschlüssel wird beim ersten Aufruf selbst erzeugt.
async function vapid() {
  let k = await db("vapid", { p_public: null, p_private: null });
  if (k) return k;
  const pair = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
  const pub = b64url(await crypto.subtle.exportKey("raw", pair.publicKey));
  const priv = await crypto.subtle.exportKey("jwk", pair.privateKey);
  return await db("vapid", { p_public: pub, p_private: priv });
}

async function ring(endpoint: string, k: { public: string; private: JsonWebKey }) {
  const url = new URL(endpoint);
  if (url.protocol !== "https:" || !HOSTS.test(url.hostname)) return db("drop_sub", { p_endpoint: endpoint });
  const key = await crypto.subtle.importKey("jwk", k.private, { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
  const data = b64url(JSON.stringify({ typ: "JWT", alg: "ES256" })) + "." + b64url(JSON.stringify({
    aud: url.origin,
    exp: Math.floor(Date.now() / 1000) + 43200,
    sub: "https://onemessagechat.github.io/OneMessage/",
  }));
  const sig = await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, key, new TextEncoder().encode(data));
  const r = await fetch(endpoint, {
    method: "POST",
    redirect: "manual",
    headers: { TTL: "86400", Urgency: "high", Authorization: "vapid t=" + data + "." + b64url(sig) + ", k=" + k.public },
  });
  if (r.status === 404 || r.status === 410) await db("drop_sub", { p_endpoint: endpoint });
  else if (!r.ok) console.log("Push-Dienst:", r.status, await r.text());
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  try {
    const body = await req.json();
    if (body.action === "key") return Response.json({ key: (await vapid()).public }, { headers: CORS });
    const { p_id, p_token, p_peer } = body;
    const targets: string[] = await db("push_targets", { p_id, p_token, p_peer }) || [];
    if (targets.length) {
      const k = await vapid();
      await Promise.allSettled(targets.map((e) => ring(e, k)));
    }
    return Response.json({ ok: true }, { headers: CORS });
  } catch (e) {
    console.log(String(e));
    return Response.json({ error: "Fehler" }, { status: 400, headers: CORS });
  }
});
