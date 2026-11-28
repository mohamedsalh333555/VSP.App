# VSP — Arena Prestige | Design Specification V3.1

**Version:** 3.1 — Arena Prestige Hybrid Final Art Direction  
**Date:** 2026-11-28  
**Branch:** `feat/vsp-recovery-gamification-ds`  
**Baseline Commit:** `12f64fe5`  
**Scope:** Visual Redesign Only — Zero business logic, XP rules, DB, or navigation changes.

---

## 1. Hybrid Direction Mapping

| Screen / Component | Direction Source | Key Treatment |
|---|---|---|
| Team Hero Banner | Dir A + B hybrid | Chamfered sport card frame; shield floats **above** card boundary |
| Shield Presentation | Dir B | Floating crest 120px; glowing halo ring; overflow above container |
| Achievements Vault | Dir B | Spotlight featured trophy strip + 2×2 badge grid |
| Monthly Missions | Dir A | Chamfered sport card container; inline-border mission rows; color-coded segmented XP bars |
| Champions Podium | Redesigned (circular) | Circular medallion discs — NO tall rectangles; rank-1 gold crown 92px, rank-2 silver hex 70px, rank-3 bronze laurel 62px |
| Ranking Rows (#4+) | Dir C | Editorial high-contrast rows; 8px radius; dominant rank number |
| Championships | Dir A | Chamfered sport cards; XP prizes grid #1–#4 |
| Strongest Team | Dir A | Chamfered sport cards; team stats |
| Reward Celebrations | Dir B | Spotlight loot reveal; animated scale-in |

All eight screens unified under a single **Arena Prestige** design language.

---

## 2. Art Direction Identity

**Name:** Arena Prestige  
**Tagline:** Premium Football Competitive Experience  
**Visual Character:** Dark cinematic sports identity — stadium drama, material precision, competitive prestige

### 2.1 Color Tokens

| Token | Value | Usage |
|---|---|---|
| `--bg-primary` | `#050608` | Page background |
| `--bg-secondary` | `#07080B` | Card/panel fill |
| `--bg-surface` | `#0D0F14` | Elevated surface |
| `--bg-glass` | `rgba(255,255,255,0.04)` | Glass panels |
| `--border-glass` | `rgba(255,255,255,0.08)` | Panel borders |
| `--cta-primary` | `#9FDF02` | All primary CTAs — **FLAT, zero glow** |
| `--text-primary` | `#FFFFFF` | Headings |
| `--text-secondary` | `rgba(255,255,255,0.65)` | Body / labels |
| `--text-muted` | `rgba(255,255,255,0.35)` | Disabled / placeholder |

### 2.2 Tier Color Tokens

| Tier | Color |
|---|---|
| Silver | `#CBD5E1` |
| Gold | `#F59E0B` |
| Diamond | `#38BDF8` |
| Elite | `#A855F7` |
| Legendary | `#F97316` |
| Immortal | `#FFE082` |

### 2.3 Typography

| Role | Font | Weight | Size |
|---|---|---|---|
| Arabic primary | Tajawal | 700 | 18–28px |
| English primary | Poppins | 700 | 18–28px |
| Body Arabic | Tajawal | 400–500 | 13–15px |
| Body English | Poppins | 400–500 | 13–15px |
| Numbers / Stats | Poppins | 800 | 24–48px |

---

## 3. Component Architecture

### 3.1 Corner Radius Rules

| Component Type | Radius | Rule |
|---|---|---|
| Hero banner | Chamfered `clip-path` | Sports focal element only |
| Championships card | Chamfered `clip-path` | Sports focal element only |
| Strongest Team card | Chamfered `clip-path` | Sports focal element only |
| Mission item container | Chamfered `clip-path` | Sports focal element only |
| Standard info panels | `22px` | Dir B style — `.ap-panel` |
| Ranking rows #4+ | `8px` | Dir C editorial — `.rank-row` |
| Ranking rows #1–3 | `0` (full-width) | Podium display only |
| Buttons | `12px` | Uniform |

### 3.2 Key CSS Classes

```
.ap-hero              — Hero banner chamfered frame
.ap-floating-shield   — Shield floats above card boundary (overflow visible)
.ap-sport-card        — Chamfer via clip-path for sports focal elements
.ap-panel             — Soft 22px radius info panel (Dir B style)
.ap-podium-disc       — Circular medallion display (rank-1: 92px, rank-2: 70px, rank-3: 62px)
.rank-row             — Dir C editorial rows, 8px radius
.mission-item         — Inline border mission row (no clip-path)
.ap-shield-halo       — Glow halo ring around shield
.ap-xp-bar-segment    — Segmented XP progress bar segments
```

### 3.3 Chamfer Clip-Path Specification

```css
clip-path: polygon(
  16px 0%, calc(100% - 16px) 0%,
  100% 16px, 100% calc(100% - 16px),
  calc(100% - 16px) 100%, 16px 100%,
  0% calc(100% - 16px), 0% 16px
);
```
Applied **only** on: `.ap-hero`, `.ap-sport-card` (Championships, Strongest Team, Missions container).  
All other panels → `border-radius: 22px`.

---

## 4. 3D Asset Inventory

| Asset File | Role | Dimensions |
|---|---|---|
| `shield_silver.png` | Silver tier shield | 512×512 |
| `shield_gold.png` | Gold tier shield | 512×512 |
| `shield_diamond.png` | Diamond tier shield | 512×512 |
| `shield_elite.png` | Elite tier shield | 512×512 |
| `shield_legendary.png` | Legendary tier shield | 512×512 |
| `shield_immortal.png` | Immortal tier shield | 512×512 |
| `trophy_championship.png` | Championship trophy | 512×512 |
| `trophy_strongest_team.png` | Strongest Team trophy | 512×512 |
| `podium_crown_1st.png` | Gold crown medallion — rank 1 | 512×512 |
| `podium_silver_2nd.png` | Silver hex crest — rank 2 *(new)* | 512×512 |
| `podium_bronze_3rd.png` | Bronze laurel medallion — rank 3 | 512×512 |
| `badge_champion.png` | Champion achievement badge | 256×256 |
| `badge_streak.png` | Streak achievement badge | 256×256 |
| `badge_rival.png` | Rival achievement badge | 256×256 |
| `badge_locked.png` | Locked/upcoming badge | 256×256 |
| `campaign_arena_hero.jpg` | Stadium tunnel backdrop | 1920×1080 |

**Total assets:** 16 files — zero missing slots.

---

## 5. Exact Business Values (Read-Only — Do Not Modify)

### XP Thresholds
| Tier | XP Required |
|---|---|
| Silver | 1,500 |
| Gold | 3,000 |
| Diamond | 5,000 |
| Elite | 8,000 |
| Legendary | 12,000 |
| Immortal | 15,000+ |

### Ranking Points
| Result | Points |
|---|---|
| Win | 3 pts |
| Draw | 1 pt |
| Loss | 0 pts |

### Prize Zones
| Zone | Reward |
|---|---|
| Ranks 1–5 | 1,500 EGP cash |
| Ranks 6–10 | Free hour |
| Ranks 11+ | Competition zone |

### Strongest Team Prizes
| Rank | XP Prize |
|---|---|
| #1 | 1,400 XP |
| #2 | 1,100 XP |
| #3 | 800 XP |
| #4 | 600 XP |

### Challenges
60 weighted challenges total — XP per challenge participation preserved exactly.

---

## 6. Mandatory Improvements Status

| # | Requirement | Status |
|---|---|---|
| 1 | Reduce chamfered corners — only on sports focal elements | ✅ DONE |
| 2 | Shields & badges stronger visual presence | ✅ DONE — 120px floating shield |
| 3 | Unified 3D asset lighting/material/angle | ✅ DONE — consistent dark studio render |
| 4 | Podium redesign — circular medallions, no tall rectangles | ✅ DONE — ap-podium-disc |
| 5 | Original sports graphics for Championships & Strongest Team | ✅ DONE — trophies + sport cards |
| 6 | Visual hierarchy improvements for numbers & rewards | ✅ DONE — 800w Poppins 48px stats |
| 7 | Complete silver 2nd-place podium asset | ✅ DONE — podium_silver_2nd.png |
| 8 | Remove all experimental/technical labels from UI | ✅ DONE — zero "Dir A/B/C", "QA", "MISSING" labels |
| 9 | Preserve design system identity & rules | ✅ DONE |
| 10 | Match only actually-existing functionality | ✅ DONE — zero new screens or flows |

---

## 7. Inviolable Constraints

- ❌ Zero VSP Coins / virtual currency UI anywhere
- ❌ Zero outer glow on `#9FDF02` CTA outside Home screen
- ❌ Zero new screens, tabs, or navigation flows
- ❌ Zero DB schema, RLS, or permission changes
- ❌ Zero XP/ranking rule changes
- ✅ Arabic RTL primary; English LTR supported via `direction: ltr` isolate
- ✅ `bidi-ltr` isolate on all numbers
- ✅ Exact EGP & XP values from Section 5

---

## 8. Studio Files

| File | Description |
|---|---|
| `index.html` | Studio shell — AR/EN toggle, 390px/430px, compare/single modes |
| `studio/styles-arena-prestige.css` | Full Arena Prestige CSS architecture |
| `studio/app-arena-prestige.js` | Full JS — 8 screens: hero, my_team, missions, achievements, new_zero, podium, championships, public_profile |

---

## 9. Capture Verification

**21 captures in `captures/round1/`** — all verified:

```
totalBroken: 0
consoleErrors: []
```

See `QUALITY_GATE_RESULTS.md` for full gate log.

---

*This document is a Visual Design Specification only. No Flutter/lib code changes may begin until this spec is explicitly approved with "نفّذ".*
