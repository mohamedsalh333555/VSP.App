# Multi-court foundation rollout — 2026-12-02

Scope: additive schema only, not a feature launch. The same SQL was applied to Staging (20261202002621) and Production (20261202002731) via Supabase. The Production version is canonical in the repository. Before a future CLI migration push, reconcile the Staging migration history with the canonical version after comparing SQL; never rerun this migration against an existing table. No migration history was altered manually.

Verified on Staging: RLS enabled, no anon/authenticated table access, unique owner, two courts linked to same facility, cross-owner linkage rejected, and test fixtures rolled back. Counts unchanged: 41 stadiums, 116 bookings. Verified on Production after applying: RLS enabled, no client read or insert, all three constraints present; 1 stadium, 12 bookings unchanged. Zero facility rows or linked stadiums in both environments. No production writes to existing booking or stadium rows.

Known intentional state: no client RLS policies until the activation migration. The advisor reports RLS enabled with no policies (INFO). Do not grant public access until facility publication, admin/owner APIs, ownership checks and booking gates are implemented. Existing stadium_id remains booking resource. No automatic historical grouping, backfill, cleanup or activation.

Next gates: implement secure facility APIs, validate facility/court approval and maintenance, block direct bypasses, add client screens and E2E tests; review staging/production schema drift. No app deployment or data deletion authorized by this migration itself.
