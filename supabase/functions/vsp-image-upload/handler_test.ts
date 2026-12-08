import { type Actor, imageHandler, type Services } from "./handler.ts";
import { alpha, lossless, opaque, overLimit } from "./fixtures_test.ts";

const actorId = "9a968c80-c342-488a-a3a8-42cf95f9a983";
const otherId = "9a968c80-c342-488a-a3a8-42cf95f9a984";
function binary(base64: string) { return Uint8Array.from(atob(base64), (c) => c.charCodeAt(0)); }
function expect(actual: unknown, target: unknown) {
  if (actual !== target) throw new Error("Expected " + target + ", got " + actual);
}

function harness(settings: Partial<Actor & { quota: boolean; inUse: boolean }> = {}) {
  const writes: string[] = [];
  const removes: string[] = [];
  const services: Services = {
    baseUrl: "https://staging.example",
    actor: (t) => Promise.resolve(t === "valid"
      ? { id: actorId, role: settings.role ?? "player", blocked: settings.blocked ?? false }
      : null),
    reserve: () => Promise.resolve(settings.quota ?? true),
    upload: (bucket, path, _body, fmt, cache) => {
      writes.push([bucket, path, fmt, cache].join(":"));
      return Promise.resolve();
    },
    finalize: () => Promise.resolve(),
    canRemove: () => Promise.resolve(!(settings.inUse ?? false)),
    remove: (_bucket, path) => {
      removes.push(path);
      return Promise.resolve();
    },
  };
  const handle = imageHandler(() => services);
  return {
    writes, removes,
    upload: (body: BodyInit, kind = "avatar", contentType = "image/webp", token = "valid") => handle(
      new Request("https://staging.example", {
        method: "POST",
        body,
        headers: { authorization: "Bearer " + token, "x-vsp-image-kind": kind, "content-type": contentType },
      }),
    ),
    deletion: (bucket: string, path: string) => handle(new Request("https://staging.example", {
      method: "DELETE", body: JSON.stringify({ bucket, path }),
      headers: { authorization: "Bearer valid" },
    })),
    handle,
  };
}

Deno.test("decodes lossy opaque, lossy alpha and lossless alpha; immutable public URLs", async () => {
  const h = harness();
  for (const [image, w, height] of [[opaque, 32, 16], [alpha, 26, 13], [lossless, 29, 17]] as const) {
    const resp = await h.upload(binary(image));
    expect(resp.status, 201);
    const data = await resp.json();
    expect(data.width, w);
    expect(data.height, height);
    expect(data.bucket, "profile-pictures");
    expect(data.url, "https://staging.example/storage/v1/object/public/profile-pictures/" + data.path);
    expect(data.path.startsWith(actorId + "/avatar/"), true);
  }
  expect(new Set(h.writes).size, 3);
  expect(h.writes.every((v) => v.endsWith(":image/webp:31536000")), true);
});

Deno.test("never writes metadata, disguised files, corrupted frames, oversize body or dimensions", async () => {
  const h = harness();
  const image = binary(opaque);
  const metadata = new Uint8Array(image.length + 12);
  metadata.set(image);
  metadata.set(new TextEncoder().encode("EXIF\x04\x00\x00\x00GPS!"), image.length);
  new DataView(metadata.buffer).setUint32(4, metadata.length - 8, true);
  const damaged = image.slice();
  damaged.fill(0xff, 31);
  expect((await h.upload(metadata)).status, 422);
  expect((await h.upload(image.subarray(0, 31))).status, 422);
  expect((await h.upload(damaged)).status, 422);
  expect((await h.upload(binary(overLimit))).status, 422);
  expect((await h.upload(new Uint8Array(256 * 1024 + 1))).status, 413);
  expect((await h.upload(image, "avatar", "image/jpeg")).status, 415);
  expect((await h.upload(image, "constructor")).status, 400);
  expect(h.writes.length, 0);
});

Deno.test("real actor role, rate, and preflight boundaries", async () => {
  const h = harness();
  expect((await h.upload(binary(opaque), "avatar", "image/webp", "wrong-project-token")).status, 401);
  expect((await h.upload(binary(opaque), "banner")).status, 403);
  expect((await h.upload(binary(opaque), "stadium")).status, 403);
  expect((await harness({ blocked: true }).upload(binary(opaque))).status, 403);
  expect((await harness({ quota: false }).upload(binary(opaque))).status, 429);
  expect((await harness({ role: "admin" }).upload(binary(opaque), "banner")).status, 201);
  const preflight = await h.handle(new Request("https://staging.example", { method: "OPTIONS" }));
  expect(preflight.status, 204);
  expect(preflight.headers.get("access-control-allow-headers")?.includes("x-vsp-image-kind"), true);
});

Deno.test("private owner docs and selfie evidence have no public URLs or shared cache", async () => {
  const owner = harness({ role: "owner" });
  const pdf = "%PDF-1.7\nplaceholder\n%%EOF\n";
  expect((await owner.upload("not a pdf", "owner-document", "application/pdf")).status, 422);
  const response = await owner.upload(pdf, "owner-document", "application/pdf");
  expect(response.status, 201);
  const data = await response.json();
  expect(data.path.endsWith(".pdf"), true);
  expect(data.url.includes("/authenticated/owner_documents/"), true);
  expect(owner.writes[0].endsWith(":application/pdf:0"), true);
  const h = harness();
  expect((await h.upload(binary(alpha), "owner-document")).status, 403);
  expect((await h.upload(binary(alpha), "dispute-evidence")).status, 201);
  expect(h.writes[0].includes(":" + actorId + "/disputes/"), true);
});

Deno.test("delete refuses other users, arbitrary keys, and still referenced objects", async () => {
  const h = harness();
  const path = actorId + "/avatar/" + actorId + ".webp";
  expect((await h.deletion("profile-pictures", otherId + "/avatar/" + actorId + ".webp")).status, 403);
  expect((await h.deletion("profile-pictures", actorId + "/avatar/../../../brand.webp")).status, 403);
  expect((await harness({ inUse: true }).deletion("profile-pictures", path)).status, 409);
  expect((await h.deletion("profile-pictures", path)).status, 204);
  expect(h.removes[0], path);
});
