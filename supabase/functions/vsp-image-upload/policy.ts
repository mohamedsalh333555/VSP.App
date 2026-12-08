const KiB = 1024;
export const ROLES_ADMIN = new Set(["admin", "super_admin", "co_founder", "cofounder"]);
export const PROFILES = {
  avatar: { bucket: "profile-pictures", maxEdge: 512, maxBytes: 256 * KiB, public: true },
  "team-logo": { bucket: "profile-pictures", maxEdge: 512, maxBytes: 256 * KiB, public: true },
  stadium: { bucket: "stadium-images", maxEdge: 1920, maxBytes: 1024 * KiB, public: true },
  banner: { bucket: "banners", maxEdge: 1920, maxBytes: 1024 * KiB, public: true },
  "owner-document": { bucket: "owner_documents", maxEdge: 2400, maxBytes: 1536 * KiB, public: false },
  "dispute-evidence": { bucket: "owner_documents", maxEdge: 2400, maxBytes: 1536 * KiB, public: false },
} as const;
export const PDF_MAX = 10 * 1024 * KiB;

export type Kind = keyof typeof PROFILES;
export type Dimensions = { width: number; height: number };

export class GateError extends Error {
  constructor(public readonly status: number, public readonly code: string) {
    super(code);
  }
}
const invalid = () => new GateError(422, "invalid_webp");
const fourcc = (bytes: Uint8Array, start: number) =>
  String.fromCharCode(bytes[start], bytes[start + 1], bytes[start + 2], bytes[start + 3]);
const u24 = (b: Uint8Array, p: number) => b[p] | (b[p + 1] << 8) | (b[p + 2] << 16);

export function kindFrom(value: string | null): Kind {
  if (!value || !Object.hasOwn(PROFILES, value)) throw new GateError(400, "invalid_image_kind");
  return value as Kind;
}

export function allowedToUpload(kind: Kind, role: string) {
  if (kind === "banner") return ROLES_ADMIN.has(role);
  if (kind === "stadium" || kind === "owner-document") {
    return role === "owner" || (kind === "stadium" && ROLES_ADMIN.has(role));
  }
  return kind === "avatar" || role === "player";
}

export function objectPath(kind: Kind, user: string, id: string, pdf = false) {
  const prefixes = {
    avatar: user + "/avatar/",
    "team-logo": "teams/" + user + "/logos/",
    stadium: user + "/stadiums/images/",
    banner: user + "/banners/",
    "owner-document": user + "/documents/",
    "dispute-evidence": user + "/disputes/",
  };
  return prefixes[kind] + id + (pdf ? ".pdf" : ".webp");
}

export function isOwnedObject(bucket: string, path: string, user: string, role: string) {
  const uuid = "[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}";
  // Only gateway-managed paths. Never delete static assets or unclassified legacy paths.
  for (const kind of Object.keys(PROFILES) as Kind[]) {
    if (PROFILES[kind].bucket !== bucket) continue;
    const owner = kind === "banner" && ROLES_ADMIN.has(role) ? uuid : user;
    const pattern = objectPath(kind, owner, uuid).replace(/\.webp$/, kind === "owner-document" ? "\\.(webp|pdf)" : "\\.webp");
    if (new RegExp("^" + pattern + "$").test(path) && (kind !== "banner" || ROLES_ADMIN.has(role))) {
      return true;
    }
  }
  return false;
}

export async function readBounded(req: Request, limit: number) {
  const contentLength = req.headers.get("content-length");
  if (contentLength && (!/^\d+$/.test(contentLength) || Number(contentLength) > limit)) {
    throw new GateError(413, "image_too_large");
  }
  if (!req.body) throw new GateError(400, "missing_upload_body");
  const reader = req.body.getReader();
  const chunks: Uint8Array<ArrayBuffer>[] = [];
  let actualSize = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      actualSize += value.byteLength;
      if (actualSize > limit) {
        void reader.cancel().catch(() => {});
        throw new GateError(413, "image_too_large");
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }
  if (!actualSize) throw new GateError(400, "missing_upload_body");
  const bytes = new Uint8Array(actualSize);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return bytes;
}

// RFC 9649 strict static WebP envelope. Only image chunks and alpha accepted:
// no EXIF/GPS, XMP, ICC, animation, unknown metadata, trailing bytes, or ambiguous sizes.
export function inspectWebP(bytes: Uint8Array, maxEdge: number): Dimensions {
  if (bytes.length < 26 || fourcc(bytes, 0) !== "RIFF" || fourcc(bytes, 8) !== "WEBP") throw invalid();
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  if (view.getUint32(4, true) + 8 !== bytes.length) throw invalid();
  let pos = 12;
  let canvas: Dimensions | undefined;
  let frame: Dimensions | undefined;
  let alphaFlag = false;
  let alphaChunk = false;
  while (pos + 8 <= bytes.length) {
    const type = fourcc(bytes, pos);
    const size = view.getUint32(pos + 4, true);
    const start = pos + 8;
    const end = start + size;
    if (end > bytes.length || end + (size & 1) > bytes.length || ((size & 1) && bytes[end] !== 0) || frame) throw invalid();
    if (type === "VP8X") {
      if (pos !== 12 || size !== 10 || (bytes[start] & ~0x10) !== 0 || u24(bytes, start + 1) !== 0) throw invalid();
      alphaFlag = (bytes[start] & 0x10) !== 0;
      canvas = { width: 1 + u24(bytes, start + 4), height: 1 + u24(bytes, start + 7) };
    } else if (type === "ALPH") {
      if (!canvas || !alphaFlag || alphaChunk || size < 2 || (bytes[start] & 0xc0) !== 0) throw invalid();
      alphaChunk = true;
    } else if (type === "VP8 ") {
      if (size < 10 || (bytes[start] & 1) || bytes[start + 3] !== 0x9d || bytes[start + 4] !== 1 || bytes[start + 5] !== 0x2a) throw invalid();
      frame = { width: view.getUint16(start + 6, true) & 0x3fff, height: view.getUint16(start + 8, true) & 0x3fff };
      if (alphaFlag !== alphaChunk) throw invalid();
    } else if (type === "VP8L") {
      if (alphaChunk || size < 5 || bytes[start] !== 0x2f) throw invalid();
      const header = view.getUint32(start + 1, true);
      if (header >>> 29) throw invalid();
      frame = { width: 1 + (header & 0x3fff), height: 1 + ((header >>> 14) & 0x3fff) };
    } else {
      throw invalid();
    }
    pos = end + (size & 1);
  }
  if (!frame || pos !== bytes.length || !frame.width || !frame.height ||
      (canvas && (frame.width !== canvas.width || frame.height !== canvas.height))) throw invalid();
  if (frame.width > maxEdge || frame.height > maxEdge) throw new GateError(422, "image_dimensions_exceeded");
  return frame;
}

export function validatePdf(bytes: Uint8Array) {
  // Keep the existing private document flow. This is signature validation, not
  // PDF sanitization; never route these documents to a public image bucket.
  const decode = new TextDecoder();
  if (!/^%PDF-\d\.\d(?:\r|\n)/.test(decode.decode(bytes.subarray(0, 12))) ||
      !/%%EOF\s*$/.test(decode.decode(bytes.subarray(Math.max(bytes.length - 1024, 0))))) {
    throw new GateError(422, "invalid_pdf");
  }
}
