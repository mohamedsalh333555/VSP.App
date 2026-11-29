# VSP V3 — Visual Reference Board

> **Rule Compliance:** Only URLs and visual assets actually opened and verified in Chromium (`ref_*.png`) and local V2 captures (`baseline/*.png`) are recorded below. Blocked/404 pages are explicitly marked `UNAVAILABLE / BLOCKED`. No copyrighted assets or virtual currency systems ("VSP Coins") were copied.

## 1. Inspected Live Visual References (`references/`)

| Reference Source | Target URL | Capture Status | Extracted Architectural Principles | Strictly Excluded Elements |
| :--- | :--- | :--- | :--- | :--- |
| **eFootball™ Official** ([ref_efootball_official.png](./references/ref_efootball_official.png)) | `https://www.konami.com/efootball/en/` | `HTTP 200` (Verified) | Dark tunnel hero framing, bold focal hierarchy, segmented dark arena surface contrast, metallic badge depth over matte cards. | Konami Coins, gacha packs, storefront microtransactions, anime/arcadey promos. |
| **EA SPORTS FC™ 25** ([ref_eafc25.png](./references/ref_eafc25.png)) | `https://www.ea.com/games/ea-sports-fc/fc-25` *(FC UT deep URL returned 404)* | `HTTP 200` (Verified) | 28° architectural hairline grid lines on matte obsidian (`#151517`), heavy sports typography, single vibrant lime CTA pill (`#9FDF02` alignment). | FUT Points, player card market ratings, licensed club crests. |
| **League of Legends Ranked** ([ref_lol_ranked_wiki.png](./references/ref_lol_ranked_wiki.png)) | `https://wiki.leagueoflegends.com/en-us/Rank` | `HTTP 200` (Verified) | Authentic **silhouette + material escalation** across tiers (`Iron` → `Challenger`): center gem complexity, outer metallic bevels, and crown spikes increase visibly per rank. | Fantasy lore, summoners rift styling, LP division mechanics. |
| **PlayStation Trophy System** | `playstation.com/.../trophies/` | `HTTP 404` (`BLOCKED`) | *External support page returned 404.* Only general PS5 dark horizontal row/rarity hierarchy concepts were adapted conceptually without inventing uncaptured screenshots. | Trophy platinum/audio prompts, PSN avatars. |
| **VSP V2 Android Baseline** (`baseline/*.png`) | Local V2 Build (`aa30aca4`) | `VERIFIED (12 PNGs)` | Diagnosed exact weaknesses of V2 refresh: flat rounded rects, 1px borders, generic Material icons in Achievements/Podium, hollow vertical space under TeamCardHero, pastel blue progress bar fighting amber tier chrome. | N/A (Replaced across all 3 proposed V3 Directions). |
| **Antigravity Official Docs** | `antigravity.google/docs/mcp`, `/browser`, `docs.flutter.dev` | `HTTP 200` (Verified) | Verified official MCP/Browser workflow constraints & Flutter rendering capabilities. | N/A |
| **Google Stitch / Blender.org** | `stitch.withgoogle.com`, `blender.org` | `UNAUTH / 403 BLOCKED` | Stitch loaded unauthenticated blank hydration shell; Blender.org returned Cloudflare HTTP 403 challenge. | Never bypassed or falsified. |

## 2. How Each Reference Maps to VSP's 3 Studio Directions
- **Direction A (`Obsidian Arena Telemetry`)** pulls arena tunnel lighting + chamfered telemetry framing from **eFootball Matchday** and compact grid accuracy from **EA FC**.
- **Direction B (`Heraldic Championship Glass`)** pulls boundary-breaking floating 3D crests and tier metal escalation from **League of Legends Regalia**.
- **Direction C (`Kinetic Matchday Editorial`)** pulls diagonal architectural grid pitch lines (**EA FC 25**) + clean high-contrast row trophy lists and split podium lead panels.
