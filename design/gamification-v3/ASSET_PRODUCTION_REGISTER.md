# VSP V3 — Custom 3D Asset Production Register

> **Asset Policy:** Zero flat vector icons disguised as 3D assets. Every raster asset in `design/gamification-v3/assets/` was visually inspected pixel-by-pixel after alpha isolation (`512×512` transparent PNG, pitch-black flood-fill + barrier anti-alias edge cleaning). Missing/rejected slots remain explicitly flagged as **MISSING SPEC**.

| Asset ID | Target Usage | File Path | Status | Visual QA & Notes |
| :--- | :--- | :--- | :--- | :--- |
| **`shield_silver`** | Tier 1 (1,500 XP) | [shield_silver.png](./assets/shield_silver.png) | `READY (V3 New)` | Replaced weak flat-edged V2 silver asset with sculpted dark-titanium falcon crest + brushed silver bevel. |
| **`shield_gold`** | Tier 2 (3,000 XP) | [shield_gold.png](./assets/shield_gold.png) | `READY` | 24k brushed gold + obsidian crest with crown. |
| **`shield_diamond`** | Tier 3 (5,000 XP) | [shield_diamond.png](./assets/shield_diamond.png) | `READY` | Faceted ice-blue crystal shield. |
| **`shield_elite`** | Tier 4 (8,000 XP) | [shield_elite.png](./assets/shield_elite.png) | `READY` | Amethyst carbon obsidian spiked crest. |
| **`shield_legendary`** | Tier 5 (12,000 XP) | [shield_legendary.png](./assets/shield_legendary.png) | `READY` | Crimson/amber phoenix shield. |
| **`shield_immortal`** | Tier 6 (15,000+ XP & 60 Weighted) | [shield_immortal.png](./assets/shield_immortal.png) | `READY` | Flagship faceted amber crystal + titanium crown crest. |
| **`trophy_championship`** | Official Cups & Details | [trophy_championship.png](./assets/trophy_championship.png) | `READY (V3 Cleaned)` | Sculpted championship cup with carbon handle cavities isolated cleanly to true transparency. |
| **`trophy_strongest_team`** | Strongest Team 5-Trial Hub | [trophy_strongest_team.png](./assets/trophy_strongest_team.png) | `READY (V3 Cleaned)` | Winged amber-crystal hex crest on dark titanium plate. |
| **`podium_crown_1st`** | Monthly Ranking #1 | [podium_crown_1st.png](./assets/podium_crown_1st.png) | `READY (V3 Cleaned)` | Brushed gold + faceted obsidian geometric crown. |
| **`podium_silver_2nd`** | Monthly Ranking #2 | *(Not Committed)* | `MISSING / BLOCKED (HTTP 429)` | **Draft rejected visually** (contained baked `"2ND PLACE"` text + American football ball). Regeneration blocked by Gemini image API quota (`HTTP 429 RESOURCE_EXHAUSTED`). Marked with explicit `MISSING 3D SPEC` slot in Studio prototypes—zero fake icon substitution. |
| **`podium_bronze_3rd`** | Monthly Ranking #3 | [podium_bronze_3rd.png](./assets/podium_bronze_3rd.png) | `READY (V3 Cleaned)` | Bronze laurel wreath + hexagon football core; leaf-gap alpha verified. |
| **`badge_champion`** | Cup Champion Achievement | [badge_champion.png](./assets/badge_champion.png) | `READY (V3 Cleaned)` | Octagonal cobalt sapphire + gold chalice medallion. |
| **`badge_streak`** | 3-Win Streak Achievement | [badge_streak.png](./assets/badge_streak.png) | `READY (V3 Cleaned)` | Titanium rim + shattered amber energy lightning core. |
| **`badge_rival`** | 5 Distinct Rivals Achievement | [badge_rival.png](./assets/badge_rival.png) | `READY (V3 Tight Octagon Alpha)` | Brushed steel crossed-flags octagon; outer blue bloom trimmed via geometric octagon mask. |
| **`badge_locked`** | Locked Badge & 0 XP Preview | [badge_locked.png](./assets/badge_locked.png) | `READY (V3 Cleaned)` | Matte graphite metallic shield for locked/onboarding states. |
| **`campaign_arena_hero`** | Direction A Tunnel Backdrop | [campaign_arena_hero.jpg](./assets/campaign_arena_hero.jpg) | `READY (16:9)` | Dark matchday stadium tunnel floodlight atmosphere behind Hero Telemetry Deck. |

## Required Spec to Complete Missing Asset (`podium_silver_2nd`)
- **Subject:** Winged brushed silver hex crest with centered modern soccer ball core (strictly soccer, **no American football**), sculpted titanium trim.
- **Constraints:** **Zero text/numbers/labels**, isolated `#000000` background, studio rim lighting matching `podium_crown_1st` & `podium_bronze_3rd`, exported as `512×512` transparent RGBA PNG before Flutter asset bundling.
