# VSP V3 — Design Direction Comparison Matrix

> **Studio File:** [index.html](./index.html) (`?dir=compare&screen=hero&lang=ar`)  
> **Scope Constraint:** Zero business logic, XP rule, EGP prize, DB, or navigation changes. Strictly `#9FDF02` CTA only (no green neon bloom outside Home). Zero VSP Coins.

## Executive Summary of the 3 Architectural Directions

| Dimension | Direction A — Obsidian Arena Telemetry | Direction B — Heraldic Championship Glass | Direction C — Kinetic Matchday Editorial |
| :--- | :--- | :--- | :--- |
| **Visual Metaphor** | Tactical Stadium Command Deck (*eFootball Matchday*) | Ceremonial Trophy Vault & Regalia (*LoL Ranked*) | Broadcast Standings & Console Trophy Hub (*EA FC / PS5*) |
| **Container Geometry** | Asymmetric chamfered corner plates (`clip-path: polygon`), squared precision ticks | Soft organic vaulted glass (`border-radius: 26px`) with top hairline highlight | Matte layered slate cards (`14px` radius) over `28°` diagonal pitch gridlines |
| **3D Crest Framing** | Slotted inside left/right stadium tunnel spotlight alongside tabular XP | Floating crest breaking container top boundary (`-34px` Y offset) over radial spotlight | Compact horizontal split badge inside editorial matchday ribbon |
| **Hero Surface Backdrop** | Full-bleed dark tunnel floodlight atmospheric photo (`campaign_arena_hero.jpg`) | Multi-stop twilight bronze radial vignette | Clean matte diagonal hairline pitch geometry |
| **Achievements Showcase** | Chamfered 2-column tactical vault cards with corner rarity chips | Top Featured Spotlight Case (`Featured Unlocked Trophy`) + 2-column pedestal grid | Clean horizontal Console-style trophy list rows (`border-inline-start` rarity accent) |
| **Champions Podium** | Architectural chamfered pedestal steps + `#1/#2/#3` elevated emblems | Circular radial spotlight pedestals with vaulted glass plinth tops | Split Leaderboard Lead Strip (`#1 LEADER` wide hero bar) + paired `#2/#3` cards below |
| **RTL / LTR Bidi Integrity** | High (`unicode-bidi: isolate` on numeric pairs, clean mirroring) | Very High (centered floating symmetry naturally ignores RTL asymmetry) | Very High (tabular grids mirror cleanly across AR & EN) |
| **Flutter Feasibility** | Medium-High (`ClipPath` / `CustomClipper` chamfered container + `Stack` backdrop scrim) | High (standard `Container` + `Stack` + `Transform.translate` overflow `clipBehavior: Clip.none`) | Highest (pure `Row`/`Column`/`Grid`/`CustomPaint` 28° hairline grid) |
| **Recommended Best Fit** | **Top Pick for Hero Cards, My Team & Matchday** | **Strong Pick for Public Club Showcase & Vault Modals** | **Ideal for Champions Leaderboard & Dense Mobile Lists** |

## Hybrid Recommendation for Founder Decision
- Because Flutter shares one unified Design System (`VspGamificationTheme`), we recommend **Direction A (`Obsidian Arena Telemetry`)** as the primary architectural language (chamfered cards + tunnel hero atmosphere + 6-tier shield ladder), optionally borrowing **Direction B's** Featured Spotlight case on Achievements or **Direction C's** horizontal Trophy list toggle if desired.
- See [APPROVAL_REQUIRED.md](./APPROVAL_REQUIRED.md) to sign off before any `lib/` Flutter editing starts.
