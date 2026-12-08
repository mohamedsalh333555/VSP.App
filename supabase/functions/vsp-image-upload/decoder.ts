import makeDecoder from "./decoder_glue.js";
import decoderWasm, { wasmSha256 } from "./decoder_wasm.ts";
import { type Dimensions, GateError } from "./policy.ts";

declare global {
  var _icodec_ImageData: (
    data: Uint8ClampedArray, width: number, height: number, depth: number,
  ) => { data: Uint8ClampedArray; width: number; height: number; depth: number };
}

let ready: ReturnType<typeof makeDecoder> | undefined;
async function initializeDecoder() {
  const compressed = Uint8Array.from(atob(decoderWasm), (c) => c.charCodeAt(0));
  const stream = new Blob([compressed]).stream().pipeThrough(new DecompressionStream("gzip"));
  const bytes = await new Response(stream).arrayBuffer();
  const digest = Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256", bytes)))
    .map((v) => v.toString(16).padStart(2, "0")).join("");
  if (digest !== wasmSha256) throw new Error("image_decoder_integrity_failure");
  return await makeDecoder({ wasmBinary: new Uint8Array(bytes) });
}
export async function verifyDecodedWebP(bytes: Uint8Array<ArrayBuffer>, expected: Dimensions) {
  // Embedding keeps CLI and Management API deployments identical, without
  // filesystem/network fetches from the runtime. This hook avoids DOM usage.
  globalThis._icodec_ImageData ??= (data, width, height, depth) => ({ data, width, height, depth });
  ready ??= initializeDecoder();
  const module = await ready; // Service errors remain distinguishable from invalid images.
  try {
    const decoded = module.decode(bytes);
    if (!decoded || typeof decoded === "string" ||
        decoded.width !== expected.width || decoded.height !== expected.height ||
        decoded.data.length !== expected.width * expected.height * 4) throw new Error();
  } catch {
    throw new GateError(422, "invalid_webp");
  }
}
