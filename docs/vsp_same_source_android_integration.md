# VSP same-source Android integration candidate

This branch is a reversible production-base integration of independently scoped drafts. It is not a release.

- Draft #57, pinned at `db53f973e25e62862ea94096589a771113a9b746`.
- Draft #58, pinned at `260c405af8df108805c0c939d3f89746e69bfc64`.
- Draft #59, pinned at `2cdce1661cada5626027ec08d2d96ce3725b6e10`.

## What's included
- A shared Flutter/Android source with intentionally separate staging and production application identities, callbacks and Supabase projects, with fail-closed checks. No staged fixture or demo-media path was copied.
- The production UI review rollup: shared palette, tabs, home rails, booking cards, and restricted owner/team surface changes. Production finance and data contracts were kept.
- The portable monthly standings behavior: first confirmed challenge, sport filter before pagination, points / wins / confirmed head-to-head / fewest matches. Hosted database schemas have not been changed.

## Checks required before any rollout
- Compare both variants on an Android emulator with the same sanitized fixtures, including registration, player booking, owner ops and standings, in Arabic and English. Verify two distinct packages and callbacks, and no cross-environment data access.
- Validate all remaining feature differences separately rather than wholesale staging merge. The production repository does not have the complete approved cash-reward lifecycle used by demo PR #56. Reconcile migration history and validate on an isolated schema before activating it.
- Sandbox payment and social authentication are intentionally disabled in staging until separately configured and verified. No production provider credentials or payment data may be reused there. Native iOS configuration and signing are not brought into parity by Android work.
- Do not merge main, activate rewards, deploy hosted schemas, release a store package, or ship a native hotpatch from this draft.
