# VSP image gateway

POST raw WebP with an authenticated user token, `Content-Type: image/webp` and
`x-vsp-image-kind: avatar | team-logo | stadium | banner | owner-document |
dispute-evidence`. Owner documents can use `application/pdf` (10 MiB; header
and EOF checks, not sanitization). Private evidence is never returned with a
public URL or public cache. Authorize signed reads with existing private
Storage policies. Public keys are immutable UUID paths; replace the row's
reference first, and remove the old key only after the database commit.

DELETE JSON `{ "bucket": "...", "path": "..." }` checks the actor's scope,
exact path shape, the upload ledger and known database references before calling
the official Storage API. It rejects unknown/static/legacy objects and
referenced media. For managed attachment fields, the Phase 2 database trigger locks and verifies
an active local ledger record before accepting a reference. Retirement takes a
conflicting lock and refuses to retire any still-referenced asset. Any snapshot
or optional field outside the guarded list is still subject to its existing workflow. A client with an ambiguous save
error must not request deletion until it has independently re-checked the live
row. For files left after a network interruption or app close, the service-only
ledger records candidates; do not automatically delete these until the guarded
orphan sweeper/gated reference writes are in place. When doing a manual sweep,
use a grace period and recheck references immediately before deleting via
Storage, not SQL. Never remove private documents or managed admin/brand
assets by extension/prefix alone.

## Release order

1. Apply the gateway ledger migration to the isolated staging project. Deploy
   this Edge Function only. It checks the project reference in Supabase's built-in
   `DENO_DEPLOYMENT_ID` against the actual Supabase URL and validates the JWT with
   that project's Auth API. No custom secret or cross-environment credentials.
2. Test real staging upload/read/replace/discard for every active surface and
   role, including PDF and owner/player evidence. Use a staging token against
   the production endpoint only as a negative auth test if approved; never
   submit a valid production upload test.
3. Cut clients over. Apply the require-gateway (Phase 2) migration only after
   all direct upload callers are replaced. This restriction changes writes to
   profile-pictures, stadium-images, banners and owner_documents only. Preserve
   all SELECT policies and private unused/different-purpose deposit and
   verification buckets. Remove old upload code from clients. Verify staging
   Storage REST direct writes are denied. Keep the two migrations separately
   deployable; a blind db push must not run them both before client cutover.
4. Repeat the same order in production after all staging checks and the
   production inventory pass. No sample account or images in production.

The runtime uses the metadata-free static WebP envelope from RFC 9649 plus an
embedded WASM decode (vendored decoder from pinned icodec 0.6.0, manifest libwebp v1.4.0, after the v1.3.2 fix for CVE-2023-4863). The original image never
reaches Storage. The authorized client is responsible for resampling/quality;
the server rejects unoptimized or unapproved input rather than re-compressing
a second time.

Local test: `deno test handler_test.ts` from this directory. Test harness runs
the HTTP handler with isolated fake Auth/Storage and the real WASM decoder.
For bundling verification, deploy to the isolated project and run the full
entry-point suite. Decoder WASM is embedded as source so deployments do not
depend on a static asset fetch. `decoder_wasm.ts` contains the decoded binary
checksum; licenses vendored beside it are from the pinned release.
