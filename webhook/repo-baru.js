// Cloudflare Worker: penerima webhook organisasi Horas-Tech untuk event "Repositories".
// Repo baru (dibuat atau dipindahkan ke organisasi) langsung memicu workflow sync-team-access
// dengan input `repo`, tanpa menunggu cron yang sering tertunda di GitHub.
//
// Secret Worker:
//   WEBHOOK_SECRET  sama dengan "Secret" di webhook organisasi
//   GH_TOKEN        fine-grained PAT, hanya repo Horas-Tech/.github, izin Actions: Read and write
// Cara pasang: webhook/README.md.

const ORG = "Horas-Tech";
const WORKFLOW = `https://api.github.com/repos/${ORG}/.github/actions/workflows/sync-team-access.yml/dispatches`;
const AKSI = new Set(["created", "transferred"]);

const balas = (status, teks) => new Response(teks + "\n", { status, headers: { "content-type": "text/plain" } });

async function tandaTanganSah(secret, body, header) {
  if (!secret || !header || !header.startsWith("sha256=")) return false;
  const kunci = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const sig = new Uint8Array(await crypto.subtle.sign("HMAC", kunci, new TextEncoder().encode(body)));
  const hex = [...sig].map((b) => b.toString(16).padStart(2, "0")).join("");
  const dapat = header.slice(7);
  if (dapat.length !== hex.length) return false;
  let beda = 0;
  for (let i = 0; i < hex.length; i++) beda |= hex.charCodeAt(i) ^ dapat.charCodeAt(i);
  return beda === 0;
}

export default {
  async fetch(req, env) {
    if (req.method !== "POST") return balas(405, "hanya POST");
    const body = await req.text();
    if (!(await tandaTanganSah(env.WEBHOOK_SECRET, body, req.headers.get("x-hub-signature-256")))) return balas(401, "tanda tangan tidak sah");

    const event = req.headers.get("x-github-event");
    if (event === "ping") return balas(200, "pong");
    if (event !== "repository") return balas(202, `diabaikan: event ${event}`);

    let p;
    try { p = JSON.parse(body); } catch { return balas(400, "body bukan JSON"); }
    const repo = p.repository && p.repository.name;
    if (!AKSI.has(p.action)) return balas(202, `diabaikan: aksi ${p.action}`);
    if (!p.organization || p.organization.login !== ORG) return balas(202, "diabaikan: bukan organisasi " + ORG);
    if (!repo || !/^[A-Za-z0-9._-]{1,100}$/.test(repo) || repo === ".github") return balas(202, "diabaikan: nama repo");

    const r = await fetch(WORKFLOW, {
      method: "POST",
      headers: {
        authorization: `Bearer ${env.GH_TOKEN}`,
        accept: "application/vnd.github+json",
        "x-github-api-version": "2022-11-28",
        "user-agent": "horas-tech-repo-baru",
      },
      body: JSON.stringify({ ref: "main", inputs: { repo } }),
    });
    // Gagal -> 502, supaya terlihat merah di Recent Deliveries webhook dan bisa di-Redeliver.
    if (!r.ok) return balas(502, `dispatch gagal ${r.status}: ${(await r.text()).slice(0, 300)}`);
    return balas(200, `sync-team-access dipicu untuk ${repo}`);
  },
};
