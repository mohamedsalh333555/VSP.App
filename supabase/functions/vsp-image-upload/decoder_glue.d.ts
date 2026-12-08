declare function makeDecoder(options: { wasmBinary: Uint8Array }): Promise<{
  decode(bytes: Uint8Array): { width: number; height: number; data: Uint8ClampedArray } | string | null;
}>;
export default makeDecoder;
