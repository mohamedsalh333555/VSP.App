# VSP Gamification Visual Redesign V2 — Screen, Component & Asset Inventory

**Branch Scope (No merge to `main`, No Production touch):**
- `VSP.App`: `feat/vsp-recovery-gamification-ds` (Baseline tag: `baseline-gamif-v2-12f64fe5`)
- `vsp_website`: `feat/unify-commission-paymob-fees` (Baseline tag: `baseline-gamif-v2-533e7f1`)
- `vsp-admin-panel`: `feat/unify-commission-paymob-fees` (Baseline tag: `baseline-gamif-v2-882e1b4`)

---

## 1. Screen Inventory (Audited & Redesigned)

| Platform | Screen / Route | Source File | Visual Role |
|---|---|---|---|
| Android / Flutter | Player Profile (`TeamCardHero`) | `lib/features/player/screens/profile_screen.dart` -> `lib/shared/widgets/team_card_hero.dart` | Team identity card + live Season XP & 3D shield preview |
| Android / Flutter | My Team (`فريقي`) | `lib/features/player/screens/profile_subscreens/my_team_screen.dart` | Team management, ranking points header, season progress, missions, Immortal card, free hours, achievements |
| Android / Flutter | Public Team Profile (`ملف الفريق`) | `lib/features/player/screens/team_profile_screen.dart` | Public rival inspection banner, W/D/L telemetry, season progress card, achievements |
| Android / Flutter | Champions — Monthly Teams Ranking | `lib/features/player/widgets/champion/teams_ranking_tab.dart` | Two-month competitive campaign banner, Gold/Silver/Bronze Top-3 Podium, prize-zone ranking table |
| Android / Flutter | Champions — Strongest Team | `lib/features/player/widgets/champion/strongest_team_tab.dart` | Official 4-team skills campaign banner (1,400–600 XP tiers) & live standings card |
| Android / Flutter | Champions — Championships List | `lib/features/player/widgets/champion/championships_list_tab.dart` -> `championship_card.dart` | Stadium championship cards with metallic borders and localized governorates |
| Android / Flutter | Championship Details | `lib/features/player/widgets/championship_details/*.dart` | Tournament header, matches empty state, Top Scorers `#1–#3` podium badges |
| Android / Flutter | Tournament Registration Success | `lib/features/player/screens/tournament_registration_success_screen.dart` | Post-registration Gold reveal with Reduce Motion guard and `"تخطي"` action |
| Next.js Web | Home Ranking Showcase (`/#ranking`) | `vsp_website/src/components/sections/TeamRankingShowcaseSection.tsx` | 6-tier Season Shield showcase + live monthly top 10 preview |
| Next.js Web | Full Ranking (`/ranking`) | `vsp_website/src/app/ranking/page.tsx` | Prize zones (`1–5` / `6–10` / `11+`), monthly leaderboard, Most Active teams |
| Next.js Web | Teams Directory (`/teams`) | `vsp_website/src/app/teams/page.tsx` | Public directory cards with monogram, localized governorate/sport, and shield tier badges |
| Next.js Web | Team Public Profile (`/teams/[id]`) | `vsp_website/src/app/teams/[id]/page.tsx` | Shield banner, Season XP telemetry, achievements, Strongest Team history |
| Next.js Web | Championships (`/championships`) | `vsp_website/src/app/championships/page.tsx` | Strongest Team campaign tiers (`+1,400` to `+600 XP`) and latest approved championship |
| React Admin | Gamification Seasons | `vsp_admin_panel/src/pages/GamificationSeasonsPage.jsx` | Operational season controls, XP ledger, Gold/Silver/Bronze monthly rank indicators |
| React Admin | Strongest Team Console | `vsp_admin_panel/src/pages/StrongestTeamAdminPage.jsx` | Operational scoring weights and finalization with Gold operational header cue |
| React Admin | Immortal Fulfillment | `vsp_admin_panel/src/pages/ImmortalRewardsAdminPage.jsx` | Champagne-gold `Immortal` fulfillment badge & jersey snapshot workflow |

---

## 2. Central Design System & Shared Components Inventory

| Artifact / Symbol | File | Purpose |
|---|---|---|
| `VSPDSGamification` | `lib/core/ui/tokens/vsp_design_tokens.dart` | Single source of truth for Podium Gold/Silver/Bronze, Dark Metallic Arena gradients (`arenaDark`, `arenaSurface`, `arenaElevated`, `campaignBannerGradient`, `arenaCardGradient`), XP track background, and Semantic Blue completion fill |
| `VspShieldBadge` | `lib/shared/widgets/shields/vsp_shield_badge.dart` | Hero sculpted plate (`>= 48dp`), refined slate unranked shield (`Icons.shield_outlined`), subtle tier rim lighting (zero green glow), respects `disableAnimations` |
| `VspTeamMonogram` | `lib/shared/widgets/vsp_team_monogram.dart` | Clean image fallback + `[TAG]` prefix stripping before extracting initial character |
| `VspXpProgressBar` | `lib/shared/widgets/gamification/vsp_xp_progress_bar.dart` | Tier-metallic horizontal XP bar transitioning to Semantic Blue (`#3B82F6`) when complete |
| `VspAchievementCard` | `lib/shared/widgets/gamification/vsp_achievement_card.dart` | Unified Locked/Unlocked achievement tile with tap-to-inspect reveal modal |
| `VspRewardRevealOverlay` | `lib/shared/widgets/vsp_reward_reveal_overlay.dart` | Lightweight skippable dialog reveal with 48dp Close/Skip action and Reduce Motion support |
| `shield_gold.png` | `assets/images/shields/shield_gold.png` | Regenerated `512x512` alpha PNG replacing dark blocky matte halo |
| Web Gamification Utils | `vsp_website/src/lib/gamification.ts` | Centralized `SHIELD_TIERS`, 27 Egyptian governorates map, `getPodiumRankClass`, monogram helper |
| Admin Shield Badges | `vsp_admin_panel/src/components/ui/Badge.jsx` | Added `silver`, `gold`, `diamond`, `elite`, `legendary`, `immortal`, `neutral` variants |

---

## 3. Art Direction & Scope Guarantees
- **Theme:** Premium Football Competitive Experience — dark matte arena slate (`#09090B` -> `#1A1D26`), brushed metallics, Championship Gold (`#F59E0B`), Silver (`#CBD5E1`), Bronze (`#FB923C`), Diamond (`#38BDF8`), Elite (`#A855F7`), Legendary (`#F97316`), Immortal Champagne (`#FFE082`).
- **Green Discipline:** `#9FDF02` reserved strictly for active primary CTAs and brand navigation accents; zero green borders or green ambient glow added outside Home.
- **Logic Unchanged:** Zero modifications to XP math, match ranking rules (`3/1/0`), prize tiers, seasonal duration, DB tables, migrations, or RLS policies.
