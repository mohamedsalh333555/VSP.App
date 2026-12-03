# Production-base monthly standings parity (review only)

The read-only standings helper uses production's existing monthly aggregates and verified challenge metadata. It admits teams with at least one result and no minimum score, filters by governorate and selected sport before ranking/paging, and uses points, wins, head-to-head points among the tied group (confirmed official bookings only), then fewest matches. Exact ties use the same displayed rank and are not shown on a podium that would give one tied team an artificial placement. Team ID is used only for stable page ordering. The older RPC and reward closure are unchanged. Nothing applies itself to a hosted project.

Apply this migration to an isolated database before previewing the updated Flutter client. The `get_monthly_league_standings` endpoint is new; the app shows a retryable error rather than silently presenting the wrong old rankings if it is unavailable. The display no longer promises a free hour based on a read-only table. Previously issued hours and the existing award workflow are not modified.

## Cash rules still require separate integration on this base

Production source contains `20261126040000_fix_core_team_rls_and_guards.sql` (verified challenge metadata columns) and `20261126050000_gamification_seasons_xp_ranking_shields.sql` (monthly aggregate, match trigger, and legacy closer). It does not contain the following demo-side lifecycle migrations needed for the new official cash path in PR #56:

- `20261127010000_competitive_seasons_cash_rewards.sql`: baseline entitlements and reward configuration. Its version collides in demo history with `20261127010000_unify_commission_and_paymob_tariff.sql`; never rename a hosted applied version or import the unrelated commission migration to resolve this.
- `20261127080000_competitive_rewards_lifecycle_and_hardening.sql`: periods, snapshots, audit logs and cash/lifecycle columns.
- `20261127100000_p0_security_constraints_lifecycle_fixes.sql` and `20261127110000_final_hardening_snapshot_and_e2e_fixes.sql`: authorization and legacy closer/lifecycle bridges. Extract only relevant functions and retain the stricter role checks.
- `20261127120000_p0_auth_budget_repeat_canonical.sql`: canonical period standings, budget and entitlement generation, and lifecycle gates used by #56. Notification/analytics consumers need separate parity checks.

Inventory actual applied versions/signatures in the target without writing; build a fresh test database, reconcile forward-only prerequisites, use one server read endpoint for local/official app display and confirm the same ranking feeds snapshot and entitlement creation. Verify exact ties at payment cutoffs block issuance and do not let the legacy closer create overlapping awards. Then separately validate historic periods/entitlements are unchanged and a sandbox month produces exactly ten cash entries totaling 1,450 EGP, zero new vouchers, and no outbound payments. This draft intentionally does not activate cash.

Disposable checks: install `@electric-sql/pglite` in an isolated Node workspace and run `node scripts/test_production_monthly_standings.mjs supabase/migrations/20261203221901_vsp_production_monthly_standings_parity.sql`. Tests use synthetic fixtures, not production records.
