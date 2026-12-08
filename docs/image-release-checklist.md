# VSP image release checklist

The mobile targets share source, including image picker, preview, transformations,
validation and error states. The demo Android app has a distinct package, auth callback,
disk sandbox and staging Supabase project. A production build cannot select staging.
Admin uses the same gateway protocol and its own explicit target configuration.

## Rollout

1. Verify environment in Supabase and app build. Never run image fixtures, accounts
   or imports on production. Keep private evidence/document buckets private.
2. Apply the gateway-only *additive* database migration in staging. Deploy the Edge
   Function with its handler-auth configuration and verified, patched decoder.
3. Test real signed-in uploads with controlled fixtures: player/owner avatar, team
   logo, stadium photos, banner, private image documentation and dispute flow.
   Verify that public display uses the selected environment and private access
   remains owner/admin-only. Verify transparency and orientation; check no
   EXIF/GPS/XMP; reject oversized and unsupported files without original fallback.
4. For replacement, make sure the old reference remains usable until the new
   write commits. Exercise cancellation, interrupted uploads and repeated edits;
   check that failed uploads are not referenced and shared photos are not deleted.
5. Stage enforcement only after step 3–4. Retest through app and admin UI.
   Check direct Storage writes and invalid references are denied, production
   references are rejected by staging, and both Arabic/English surfaces render
   empty states without fixture photos.
6. Build and verify APK identities from the same source. Production no-fixture
   verification uses live read-only state and normal anonymous discovery; never
   simulate a customer upload on production.
7. Only after verification, promote the gateway and clients on production before
   enforcing stricter writes. Do not remove existing buckets, private reads,
   admin permissions, identity assets, or unrelated schema or business rules.
   Record the exact refs, artifact IDs, before/after bucket inventory and outcomes
   in a private release record.

## Backout

If the client does not save/replace images after write enforcement, stop rollout
and revert only this release's write/reference constraints with a reviewed forward
migration; retain verified uploads and existing records. If a decoder or gateway
fault is suspected, block upload at the Edge Function while retaining prior data;
never fall back to raw original storage. Review pending/retired unreferenced keys
with the ledger and official Storage deletion API; never mutate storage.objects
to delete files.
