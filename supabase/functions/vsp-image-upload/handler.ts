import {
  allowedToUpload, GateError, inspectWebP, isOwnedObject, kindFrom, objectPath,
  PDF_MAX, PROFILES, readBounded, validatePdf,
} from "./policy.ts";
import { verifyDecodedWebP } from "./decoder.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-vsp-image-kind",
  "Access-Control-Allow-Methods": "POST, DELETE, OPTIONS",
  "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff",
};

export type Actor = { id: string; role: string; blocked: boolean };
export type Services = {
  baseUrl: string;
  actor(token: string): Promise<Actor | null>;
  reserve(bucket: string, path: string, userId: string, url: string): Promise<boolean>;
  upload(bucket: string, path: string, body: Uint8Array<ArrayBuffer>, contentType: string, cacheControl: string): Promise<void>;
  finalize(bucket: string, path: string): Promise<void>;
  canRemove(bucket: string, path: string): Promise<boolean>;
  remove(bucket: string, path: string): Promise<void>;
};
const json = (status: number, data: unknown) =>
  Response.json(data, { status, headers: cors });

export function imageHandler(svc: () => Services) {
  return async (req: Request): Promise<Response> => {
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
    try {
      if (req.method !== "POST" && req.method !== "DELETE") throw new GateError(405, "method_not_allowed");
      const token = /^Bearer ([^\s,]+)$/i.exec(req.headers.get("authorization") ?? "")?.[1];
      if (!token) throw new GateError(401, "unauthorized");
      const services = svc();
      const actor = await services.actor(token);
      if (!actor) throw new GateError(401, "unauthorized");
      if (actor.blocked) throw new GateError(403, "forbidden");

      if (req.method === "DELETE") {
        let data: { bucket?: unknown; path?: unknown } | null;
        try {
          data = JSON.parse(new TextDecoder().decode(await readBounded(req, 1024)));
        } catch {
          throw new GateError(400, "invalid_object");
        }
        if (!data || typeof data.bucket !== "string" || typeof data.path !== "string" ||
            !isOwnedObject(data.bucket, data.path, actor.id, actor.role)) throw new GateError(403, "forbidden");
        if (!await services.canRemove(data.bucket, data.path)) throw new GateError(409, "image_in_use");
        await services.remove(data.bucket, data.path);
        return new Response(null, { status: 204, headers: cors });
      }

      const kind = kindFrom(req.headers.get("x-vsp-image-kind"));
      if (!allowedToUpload(kind, actor.role)) throw new GateError(403, "forbidden");
      const profile = PROFILES[kind];
      const mime = req.headers.get("content-type")?.toLowerCase();
      const pdf = kind === "owner-document" && mime === "application/pdf";
      if (mime !== "image/webp" && !pdf) throw new GateError(415, "unsupported_image_type");

      const bytes = await readBounded(req, pdf ? PDF_MAX : profile.maxBytes);
      const dimensions = pdf ? null : inspectWebP(bytes, profile.maxEdge);
      if (pdf) validatePdf(bytes);
      const path = objectPath(kind, actor.id, crypto.randomUUID(), pdf);
      const url = services.baseUrl + "/storage/v1/object/" + (profile.public ? "public" : "authenticated") + "/" + profile.bucket + "/" + path;
      if (!await services.reserve(profile.bucket, path, actor.id, url)) throw new GateError(429, "upload_rate_limit");
      if (dimensions) await verifyDecodedWebP(bytes, dimensions);
      await services.upload(profile.bucket, path, bytes, pdf ? "application/pdf" : "image/webp", profile.public ? "31536000" : "0");
      await services.finalize(profile.bucket, path);
      return json(201, {
        bucket: profile.bucket, path, url, width: dimensions?.width ?? null, height: dimensions?.height ?? null,
      });
    } catch (error) {
      if (error instanceof GateError) return json(error.status, { error: error.code });
      // Raw storage errors can include paths or permission details; do not log/return them.
      console.error("image_gateway_failure");
      return json(503, { error: "image_service_unavailable" });
    }
  };
}
