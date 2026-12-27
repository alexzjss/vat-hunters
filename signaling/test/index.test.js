import assert from "node:assert/strict";
import test from "node:test";
import worker from "../src/index.js";

const ice = [{ media: "0", index: 0, candidate: "candidate:sample" }];
const packet = (setup) => ({
  sdp: "v=0\r\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\r\na=setup:" + setup + "\r\n",
  candidates: ice,
});

function setup() {
  const values = new Map();
  const env = {
    ROOMS: {
      async get(key, options) {
        const value = values.get(key)?.value;
        return options?.type === "json" ? JSON.parse(value ?? "null") : (value ?? null);
      },
      async put(key, value, options) {
        values.set(key, { value, ...options });
      },
      async list({ prefix, limit }) {
        return { keys: [...values.keys()].filter((key) => key.startsWith(prefix)).slice(0, limit).map((name) => ({ name })) };
      },
    },
  };
  return {
    values,
    request(path, method = "GET", body, token) {
      const headers = token ? { Authorization: "Bearer " + token } : {};
      return worker.fetch(new Request("https://worker.test" + path, { method, body: JSON.stringify(body), headers }), env);
    },
  };
}

test("creates a short-lived room and exchanges SDP and ICE between two hunters", async () => {
  const { request, values } = setup();
  const created = await request("/rooms", "POST", packet("actpass"));
  assert.equal(created.status, 201);
  const { code, token } = await created.json();
  assert.match(code, /^[A-HJ-NP-Z2-9]{6}$/);
  const path = "/rooms/" + code;
  assert.deepEqual(await (await request(path)).json(), packet("actpass"));
  assert.equal((await request(path + "/answer", "GET", undefined, token)).status, 204);
  assert.equal((await request(path + "/answer", "POST", packet("active"))).status, 201);
  assert.equal((await request(path + "/answer")).status, 401);
  assert.deepEqual(await (await request(path + "/answer", "GET", undefined, token)).json(), packet("active"));
  const expires = Math.floor(Date.now() / 1000) + 3600;
  for (const entry of values.values()) assert.ok(Math.abs(entry.expiration - expires) <= 1);
});

test("rejects unknown rooms, wrong methods, and invalid or oversized signals", async () => {
  const { request } = setup();
  assert.equal((await request("/rooms/AAAAAA")).status, 404);
  assert.equal((await request("/rooms/AAAAAA", "DELETE")).status, 405);
  assert.equal((await request("/rooms", "POST")).status, 400);
  assert.equal((await request("/rooms", "POST", packet("active"))).status, 400);
  assert.equal((await request("/rooms", "POST", { ...packet("actpass"), candidates: [{}] })).status, 400);
  assert.equal((await request("/rooms", "POST", { ...packet("actpass"), padding: "x".repeat(50000) })).status, 400);
});
