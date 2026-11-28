# VSP V3 — Autonomous Design Toolchain Capability Matrix

> **Audit Date:** 2026-11-28 | **Branch:** `feat/vsp-recovery-gamification-ds` | **Stage:** Phase 1 Design & Toolchain Setup (Zero App/Website/Admin Source Edits)

Every tool below was empirically tested during setup rather than assumed.

| Category | Tool / Runtime | Status | Verified Details & Role in V3 |
| :--- | :--- | :--- | :--- |
| **Skill Pack** | `.agents/skills/vsp-gamification-art-direction/SKILL.md` & `references/` | `UNAVAILABLE` | Missing from workspace, Git history, parent folders, and uploaded artifacts. Its external "9 gates" were not invented. |
| **Figma MCP** | `antigravity-plugins-partners/plugin/figma` | `NEEDS_INSTALLATION` / `NEEDS_AUTHENTICATION` | Not installed/connected locally; Founder has no existing Figma design files. Replaced by isolated local HTML/CSS/JS Visual Design Studio. |
| **Google Stitch** | `https://stitch.withgoogle.com/` | `NEEDS_AUTHENTICATION` | Rendered blank light-grey SPA hydration shell (`HTTP 200` unauthenticated) in headless Chromium; not available in Marketplace. |
| **Gemini Image Gen** | Antigravity `image-generator` subagent | `ALTERNATIVE_AVAILABLE` (Rate-Limited after 10 renders) | Generated 10 original renders; hit HTTP 429 `RESOURCE_EXHAUSTED` (~3h04m cooldown) on #2 Silver Podium retry. |
| **Browser (Playwright + Chromium)** | Node `v24.19.0` + Playwright + Chromium `1228` | `AVAILABLE` | Verified headlessly (`chrome.exe`, DPR 2x, font loading, full-page & element PNG captures). Primary visual studio QA & reference capture engine. |
| **Chrome DevTools Subagent** | Built-in `browser` subagent | `NEEDS_AUTHENTICATION` / `NEEDS_SETUP` | Failed with missing `DevToolsActivePort` at `Google\Chrome\User Data\DevToolsActivePort`. Requires Chrome launched with remote debugging if interactive live-browser driving is needed later. |
| **Chrome DevTools MCP** | `antigravity-plugins-official/plugin/chrome-devtools-plugin` | `NEEDS_INSTALLATION` | Listed in Agent Marketplace; not installed. Playwright Chromium fulfills automated capture locally. |
| **Blender** | `https://www.blender.org/` | `NEEDS_INSTALLATION` | No `blender` binary found in `PATH` or `C:\Program Files\Blender Foundation`; site returned `HTTP 403` Cloudflare challenge to automated browser. |
| **Python Imaging** | `Python 3.14.2` + `Pillow` + `numpy` | `AVAILABLE` | Used for pitch-black exterior flood-fill + barrier edge feathering (`512x512` alpha PNGs). `cv2`, `cairosvg`, `rembg` are `UNAVAILABLE`. |
| **Design Prototype Stack** | Self-contained HTML/CSS/JS Studio | `AVAILABLE` | Drives 3 architectural Art Directions, 8 VSP Gamification screens + 3D Asset Vault, AR RTL + EN LTR, `390px`/`430px` viewports & V2 side-by-side comparison. |
| **Flutter SDK & Android AVD** | `Flutter 3.32.8` + `Pixel_9` AVD (`adb.exe`) | `AVAILABLE` | Verified ready for post-approval Stage 2 implementation. Held untouched until Founder signs off on V3 visual direction. |
| **Git / GitHub** | `git` HTTPS push / `gh` CLI | `ALTERNATIVE_AVAILABLE` | `gh` CLI is `NEEDS_INSTALLATION`; authenticated `git` CLI (`origin feat/vsp-recovery-gamification-ds`) works cleanly. |
