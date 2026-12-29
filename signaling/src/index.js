const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const ttl = 3600;
const bodyLimit = 48 * 1024;

function json(data, status = 200) {
  return new Response(status === 204 ? null : JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

async function readSignal(request, kind) {
  if (!request.body || Number(request.headers.get("Content-Length")) > bodyLimit) return null;
  const reader = request.body.getReader();
  const decoder = new TextDecoder();
  let size = 0;
  let text = "";

  try {
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > bodyLimit) {
        await reader.cancel();
        return null;
      }
      text += decoder.decode(value, { stream: true });
    }
    const value = JSON.parse(text + decoder.decode());
    const setup = kind === "offer" ? /^a=setup:actpass\r?$/m : /^a=setup:(active|passive)\r?$/m;
    if (typeof value?.sdp !== "string" || value.sdp.length > 16000 ||
        !/^v=0\r?\n/.test(value.sdp) || !value.sdp.includes("m=application ") || !setup.test(value.sdp) ||
        !Array.isArray(value.candidates) || value.candidates.length > 64) return null;

    const candidates = [];
    for (const entry of value.candidates) {
      if (typeof entry?.media !== "string" || entry.media.length > 100 ||
          !Number.isInteger(entry.index) || entry.index < 0 || entry.index > 16 ||
          typeof entry.candidate !== "string" || entry.candidate.length > 1500 ||
          !/^(a=)?candidate:/.test(entry.candidate)) return null;
      candidates.push({ media: entry.media, index: entry.index, candidate: entry.candidate });
    }
    return { sdp: value.sdp, candidates };
  } catch {
    return null;
  }
}

function room(env, code) {
  return env.ROOMS.get(env.ROOMS.idFromName(code));
}

async function createRoom(request, env) {
  const offer = await readSignal(request, "offer");
  if (!offer) return json({ error: "invalid_offer" }, 400);
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = Array.from(crypto.getRandomValues(new Uint8Array(6)), (byte) => alphabet[byte % 32]).join("");
    const created = await room(env, code).fetch("https://room/", { method: "PUT", body: JSON.stringify(offer) });
    if (created.status === 409) continue;
    const { token } = await created.json();
    return json({ code, token }, 201);
  }
  return json({ error: "try_again" }, 503);
}

// Durable Object, e não KV: o KV pode levar mais de 60 s para mostrar a resposta ao host,
// e o ICE do convidado desiste em cerca de 40 s. Aqui a leitura é imediata.
export class Room {
  constructor(state) {
    this.storage = state.storage;
  }

  async fetch(request) {
    const data = await this.storage.get("room");
    const live = data && data.expires > Math.floor(Date.now() / 1000) ? data : null;
    if (request.method === "PUT") {
      if (live) return json({ error: "code_taken" }, 409);
      const offer = await request.json();
      const token = crypto.randomUUID();
      const expires = Math.floor(Date.now() / 1000) + ttl;
      await this.storage.delete("answer");
      await this.storage.put("room", { token, expires, offer });
      await this.storage.setAlarm(expires * 1000);
      return json({ token }, 201);
    }
    if (!live) return json({ error: "room_not_found" }, 404);
    if (!new URL(request.url).pathname.endsWith("/answer")) return json(live.offer);

    if (request.method === "POST") {
      if (live.expires - Math.floor(Date.now() / 1000) < 60) return json({ error: "room_expiring" }, 410);
      const answer = await readSignal(request, "answer");
      if (!answer) return json({ error: "invalid_answer" }, 400);
      if (await this.storage.get("answer")) return json({ error: "room_full" }, 409);
      await this.storage.put("answer", answer);
      return json({ accepted: true }, 201);
    }
    if (request.headers.get("Authorization") !== "Bearer " + live.token) {
      return json({ error: "unauthorized" }, 401);
    }
    const answer = await this.storage.get("answer");
    return answer ? json(answer) : json(null, 204);
  }

  async alarm() {
    await this.storage.deleteAll();
  }
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname;
    if (path === "/rooms" && request.method === "POST") return createRoom(request, env);
    const match = /^\/rooms\/([A-HJ-NP-Z2-9]{6})(\/answer)?$/.exec(path);
    if (!match) return json({ error: "not_found" }, 404);

    const [, code, answerPath] = match;
    if (request.method !== "GET" && !(answerPath && request.method === "POST")) {
      return json({ error: "method_not_allowed" }, 405);
    }
    return room(env, code).fetch(request);
  },
};
