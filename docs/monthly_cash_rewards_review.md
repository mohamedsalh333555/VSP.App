# VSP monthly cash rewards: production-base review only

This is the isolated preview for the December 3 decision: the top ten teams get 400/200/150/100/100/100/100/100/100/100 EGP (1,450 EGP total); no booking vouchers. Compare [demo PR #56](https://github.com/mohamedsalh333555/VSP.App/pull/56) and the [production standings prerequisite #59](https://github.com/mohamedsalh333555/VSP.App/pull/59).

## What this migration can and cannot do

- The two tables and snapshot function live in the unexposed schema `vsp_monthly_reward_review`. No browser, API, admin, service-role, payout, booking or scheduler path invokes this function. No period is seeded; reviews are disabled by default, and RLS plus the absence of grants keep all app roles out.
- A database-owner review must configure an explicit Cairo month, season, one normalized governorate and EGP 1,450 cap for the Football cohort. The current draft allows at most one cohort per month. It never issues payable cash, credits balances, creates vouchers, books slots, or changes historic redemption or the legacy closer.
- Snapshot generation calls the same production-base canonical ranking helper as #59, with no fallback to the older standings. It requires a closed Cairo calendar month and ten eligible, unique positions. A tie involving a prize position, a known legacy award for the scope, a missing helper, fewer than ten teams, or insufficient budget blocks the whole snapshot. Same-scope replays return the existing frozen rows; a scope lock and database uniqueness prevent duplicating the snapshot.
- Existing live objects checked by metadata only: `competition_seasons`, `team_monthly_rankings`, and `monthly_champion_awards` exist. The new cash period/entitlement system and canonical review helper are not assumed to exist on live. This draft does not import conflicting demo migration versions or unrelated commission changes.

## Disposable proof

Install `@electric-sql/pglite@0.6.1` in a disposable Node workspace. Run the test with this migration and the exact canonical SQL from #59, `supabase/migrations/20261203221901_vsp_production_monthly_standings_parity.sql` (Git blob `6f683a251322a7ce39056b80f657c973db04d5c1`); neither needs to be applied to a hosted database.

```sh
node scripts/test_monthly_cash_reward_review.mjs \
  supabase/migrations/20261206000300_vsp_monthly_cash_rewards_review.sql \
  /isolated-copy/20261203221901_vsp_production_monthly_standings_parity.sql
```

The test synthetic database first omits the canonical helper to verify the safe failure, then exercises the real helper. It verifies 0 default writes, no grants, cap, one cohort, legacy overlap, future month, underfilled/top-10 cutoff tie, qualified zero-point team, exact payout projection, replay after standings change, and no payable entitlements or legacy changes.

## Native concurrency and closer isolation

The **Monthly cash reward SQL review** GitHub job uses an ephemeral PostgreSQL 17 service with no published ports, database URL, hosted credentials, or payout code. It pins the exact canonical source checkout and verifies its Git blob. The test holds one database transaction after freezing, observes the second native database session waiting on the same scope lock, commits the first, and asserts the waiter returns the identical result with no second row. It also installs only the exact legacy closer from the production-base source migration, checks its definition remains unchanged, and tests unaffected old-month closure and overlap detection after the legacy closer later issues an award in the review scope. Old closer coexistence is intentionally not payout activation or an atomic production exclusion.

## Before a separate activation review

1. Confirm the first official Cairo month, covered governorate and exact funded budget; if fewer than ten qualifiers, leave held for a policy decision rather than inventing distributions. Exact unresolved ties stay held unless the owner approves a fair resolution procedure. Existing valid legacy awards remain redeemable.
2. Verify the application, website and admin use the same canonical standings and explicitly distinguish projected vs final rewards. Historical Cash/XP/Coin rules must not drift.
3. Build and verify a separate idempotent entitlement and disbursement path with funding, receipt reconciliation and audit. Atomically exclude opted-in cash scopes from the legacy closer before any real awards; read-only overlap detection in a review snapshot is not that deployment control. Test concurrent closing, budget reservation, retry and manual approval in isolation.
4. No production configuration, scheduling, release or payment is authorized by this review migration alone.
