# VSP — Master Remediation & Visual Quality Backlog (Phase 01 Baseline)

**Baseline Verification Commits (Safe Local Recovery Tags Created):**
- `VSP.App` (`feat/vsp-recovery-gamification-ds` — PR #47): `8f3c8927` (tag: `baseline-pr47-8f3c8927`)
- `vsp_website` (`feat/unify-commission-paymob-fees` — PR #5): `5c63969` (tag: `baseline-pr5-5c63969`)
- `vsp-admin-panel` (`feat/unify-commission-paymob-fees` — PR #11): `978c452` (tag: `baseline-pr11-978c452`)
- **Production (`mktqkddbcddrxjxabdua`):** Strictly untouched; ZERO merges to `main`.

---

## Deduplicated Engineering & Visual Remediation Backlog

### Batch A — P0 Operational, Financial & Runtime Blockers (Phase 02)
1. **MRB-P0-01 (`Edge Functions` Deployment & Secrets Gap on Staging):**
   - Active functions needed in Staging: `create_paymob_intention`, `paymob_webhook`, `process_paymob_refund`, `fcm_push`, `fcm_queue_worker` (verify whether `fcm_queue_worker` is invoked or if `handle_new_notification_fcm` calls `fcm_push` directly).
   - **Blocker Check:** `npx supabase secrets list --project-ref vtwgqyxglevcsxwdmhop` confirms ONLY `PAYMOB_API_KEY` exists on Staging; `PAYMOB_SECRET_KEY`, `PAYMOB_PUBLIC_KEY`, `PAYMOB_HMAC_SECRET`, `PAYMOB_INTEGRATION_ID_CARD`, `PAYMOB_INTEGRATION_ID_WALLET`, and `FIREBASE_JSON`/`FIREBASE_SERVICE_ACCOUNT` are missing -> document `BLOCKED` where Sandbox keys are missing while deploying non-blocked/deployable functions safely, AND fix hardcoded Prod URLs in Staging triggers (`handle_new_notification_fcm`, `trigger_cancellation_refund_worker`).
2. **MRB-P0-02 (`vsp_website` `/` Home SSR Crash & `/en` Loading Stall):**
   - Root cause (`task-5509.log`): `next/image` throws `Invalid src prop (https://images.unsplash.com/...)` because `next.config.mjs` only allows `*.supabase.co`. Also `next.config.mjs` CSP hardcodes `mktqkddbcddrxjxabdua.supabase.co` instead of env origin, and image components lack fallback on invalid/broken remote URLs.
3. **MRB-P0-03 (`vsp_website` `/teams` SSR Crash & Least-Privilege Privacy):**
   - Root cause: `teams_public` (`security_invoker = true`) fails for `anon` (`42501 permission denied for view teams_public`) because `teams` RLS restricts `SELECT` to `authenticated`.
   - Fix safely: NEVER grant broad `anon` table access on `teams`! Create a narrow `SECURITY DEFINER` RPC `get_public_teams_directory` + `get_public_team_detail` exposing ONLY non-PII public directory columns (`id, name, logo_url, governorate, sport_type, matches_played, wins, draws, losses, championships_won, bio`) with `GRANT EXECUTE TO anon, authenticated`.
4. **MRB-P0-04 (`VSP.App` Checkout Financial Display Discrepancy — `325.8` vs `325.82`):**
   - Root cause: `PaymentCountdownHeader` (`payment_countdown_header.dart:37`) and `PaymentSecurityFooter` (`payment_security_footer.dart:71,74`) use `.toStringAsFixed(1)` while `PaymentBreakdownCard` (`payment_breakdown_card.dart:233,240,246`) and `Paymob` intention use exact 2 decimals (`325.82`), and `checkout_financial_card.dart:134,143` uses `.toStringAsFixed(1)`.
   - Fix: Route ALL monetary formatting through `VSPFinancialFormatter.formatCurrency(..., decimals: ...)` (`325.82 ج.م` / `325.82 EGP`) matching exact server/Paymob piaster total.
5. **MRB-P0-05 (`VSP.App` Verify Email OTP RTL Reversal):**
   - `verify_email_screen.dart:250-262`: Wrap 6-box OTP `Row` in `Directionality(textDirection: TextDirection.ltr)` so codes enter/read left-to-right regardless of Arabic UI.

### Batch B — Legacy Business Rules Removal (Phase 03)
6. **MRB-LEG-01 (`Cash Payments & Deposits`):**
   - Remove cash-as-option / `"عربون"` / `"كاش مطلوب تحصيله"` / `"تحصيل كاش ونقدي"` from active booking/stadium/analytics/bookings/dashboard copy in `VSP.App` (`stadium_status`, `owner_analytics_tab`, `owner_bookings_screen`, `payment_breakdown_card`, `player_booking_cancel_dialog`), `vsp_website`, and `vsp-admin-panel` (`confirmCashBooking` live CTA, Dashboard `"السعر / العربون"` header) — **preserving** historical read-only display for existing historical ledger rows!
7. **MRB-LEG-02 (`Owner Subscriptions / Free / Pro`):**
   - Remove live nav/sidebar/footer entry points to `"باقات الاشتراك"` (`Navbar.tsx`, `Footer.tsx`) and `OwnerSubscriptionsPage` menu link (`AdminSidebar.jsx`) + dead comment/no-op stubs if exposed in UI (`owner_main_screen`, `facility_upgrade_bottom_sheet`), while preserving historical table data.
8. **MRB-LEG-03 (`Old 1v1 League / Old Team League / Old ELO / Old No-Show / VSP Copilot AI`):**
   - Remove deprecated standalone `1v1 League` routes/sidebar navigation (`League1v1Page` in Admin Sidebar, standalone `elo`/`copilot` AI buttons in Owner Dashboard header & profile) — **strictly keeping** `أقوى فريق` (`Strongest Team` 4-team / 5-player + GK skills championship)! Clean `"VSP Copilot AI"` sparkles icon/placeholder copy where visible.
   - Review `VSPDSColors.aiIcon*` and `owner_dashboard_header` AI Copilot references.

### Batch C — Global Design System, Approved Brand Colors & Localization (Phases 04 & 05)
9. **MRB-DS-01 (Mandatory Brand Rule — STRICT SINGLE GREEN `#9FDF02` ONLY):**
   - **FORBIDDEN:** Zero `#22C55E`, `#25D366`, `#10B981`, `#CCFF00`, or Tailwind `emerald-*` / `green-*` across `VSP.App`, `vsp_website`, and `vsp-admin-panel`!
   - **Success Color Rule:** Use approved non-green semantic token (`info` / `blue500 = #3B82F6` or `tierDiamond = #38BDF8` distinct from info, OR explicit `VSPDSColors.blue500` with check-circle icon + clear success text, ensuring color is never the sole indicator). Keep `Glow` effects strictly on **Home** screen only; remove decorative green borders/glows/menu titles (`VSPMenuItem`) elsewhere!
10. **MRB-DS-02 (Cross-Platform Tokens, Surfaces & Typography Sync):**
    - Consolidate `vsp_website` 7 dark grays to canonical 3 (`#09090B`, `#18181B`/`#141417`, `#27272A`); fix `Admin` `bg-vsp-card` vs `bg-vsp-surface` separation + `.glow-accent` `204,255,0 -> 159,223,2`; fix `VSPSpacing.xl` (`32.0` vs `20.0`); load real `Tajawal` + `Poppins` in Website & Admin; fix `Badge.jsx` semantic variants (non-green!).
11. **MRB-LOC-01 (Centralized Arabic/English & RTL/LTR Engine):**
    - Fix Arabic `letterSpacing: 0.0` & `height >= 1.35` centrally (`vsp_design_tokens.dart` + offending screens); localize governorates (`Cairo/Aswan/Matrouh` -> AR/EN mapper helper), dates/times (`Nov 28`, `10 PM-11 PM`), statuses (`draft/active/cancelled/ongoing/eligible/pending`), metrics (`pts -> نقطة`, `0W-0D-0L -> ف-ت-خ`, `-100.0%` LTR span), **`eg -> EGP`** in `vsp_financial_formatter.dart`/cards, Unicode isolate for `[DEMO]`, global error screen (`12_`), `SelectRoleScreen` + `LoginFooter` AR/EN, and translate remaining Arabic `AdminSidebar` items in English (`16_`).
    - Fix reversed RTL arrows (`->` to logical directional `Iconsax` / Tailwind `rtl:rotate-180`), Western digits (`0-9`) + `tabularFigures` across financial screens & timestamps.

### Batch D — Visual Quality Across All 4 Surfaces (Phase 06)
12. **Website:** Hero visible `h1` + primary CTA, unify 6 Shields (`Silver -> Immortal #FFE082`) & fix `/ranking` bare `#` row numbers + `Aswan` localization, populate empty Footer support column (`الدعم الفني والتواصل`), remove retired `"باقات الاشتراك"`, align Contact & Delete Account form placeholders/submit buttons, fix `h2 -> h4` heading order & Navbar `aria-label`.
13. **Admin Panel:** Fix RTL Sidebar clipping (`min-w-0 flex-1 overflow-x-hidden`), simplify `Payout Ledger` 11 columns (`whitespace-nowrap dir="ltr"` for `#ID` + detail drawer), strip `[` in Owner Audit avatar (`[DEMO]`), remove empty `()` on Immortal rewards without team, fix `text-zinc-500` contrast -> `text-zinc-400` + `>= 12px`, remove `select-none` on Login.
14. **Player & Owner App:** Add bottom safe padding (`>= 100dp`) under floating `BottomNavigationBar`; compact `"لم نصل إلى <City> بعد"` banner when active matches exist; shrink empty 450px stadium hero void + hide empty square badge + show `"ملعب جديد"` instead of `4.5 (0)`; fix `تحميل صورة` button contrast; fix Podium empty avatars with team monogram & prevent reward chip truncation; add fade gradient to DatePicker (`09_`) & pill radius on dialogs (`11_`); flatten redundant nested `300 ج.م` owner dashboard card + increase `"كشف الحساب"` target to `48dp`; disable export button when ledger is empty (`43_`).

### Batch E — Financial Data Integrity, Accessibility, PDPL Tech, CI & Tests (Phases 07, 08, 09, 11)
15. **MRB-FIN-01 (`Admin Dashboard 0 ج.م` & `v_financial_reconciliation` Key Mismatch):**
    - Verified SQL root cause in Staging: `v_financial_reconciliation` queried wrong JSON keys (`completed_online_revenue`, `escrow_online_revenue`, `total_vsp_commission`) from `get_owner_financial_summary()` which actually returns **`realized_online_revenue`**, **`upcoming_online_revenue`**, **`total_platform_fees`** -> forcing all online volumes in `v_financial_reconciliation` to `0`! PLUS `adminService.js:1211` swallowed `reconRes.error` instead of flagging `financialUnavailable: true`.
16. **MRB-A11Y-01 (Accessibility):** Add `Semantics`/tooltip to ALL `NAF="true"` buttons (Welcome Next, `VSPBackButton`, Password eye, Location GPS, Booking list actions), raise touch targets (`Skip`, `Login` link, GPS, `"كشف الحساب"`) to `>= 48dp`.
17. **MRB-CI-01 (CI APK Build & Cross-OS Goldens):** Fix `.github/workflows/ci.yml` missing `--flavor prod` when `flavorDimensions += "env"` is active in `build.gradle.kts`; verify Windows vs Linux FreeType golden rasterization cleanly without deleting tests or loosening tolerances.
18. **MRB-PDPL-01 (Safe Engineering PDPL Items):** Fix auto-cleanup / signed-url guarantees in `no_show_dispute_service.dart` (already switched to private `owner_documents`), confirm account deletion / export readiness notes & non-claims on legal licensing/Supabase paid plan (`BLOCKED` without founder approval).
