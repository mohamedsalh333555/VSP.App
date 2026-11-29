# VSP V3 — MCP & Plugin Connection Status

> **Workspace Config Inspected:** `.agents/mcp_config.json` & Antigravity Plugin Account Registry (`list_plugin_accounts`)

| Integration / Server | Configured? | Connection Status | Constraints & Operational Decision |
| :--- | :--- | :--- | :--- |
| **`supabase` MCP** | Yes (Project `mktqkddbcddrxjxabdua`) | `AVAILABLE` (Read/Guardrail Blocked for Writes) | **STRICTLY READ-ONLY / DO NOT MUTATE.** Points at Production project; gamification V3 is visual-only and requires zero DB/RLS changes. |
| **Figma MCP** (`antigravity-plugins-partners/plugin/figma`) | No (Catalog only) | `NEEDS_INSTALLATION` + `NEEDS_AUTHENTICATION` | Not needed from Founder because Visual Design Studio prototypes replace manual Figma files; available to install if collaborative Figma export is desired later. |
| **Chrome DevTools MCP** (`antigravity-plugins-official/plugin/chrome-devtools-plugin`) | No (Catalog only) | `NEEDS_INSTALLATION` | Optional. Local headless Playwright + Chromium `1228` provides repeatable automated PNG captures at DPR 2x. |
| **Antigravity Built-in `browser` Subagent** | Yes (Built-in) | `NEEDS_SETUP` | Missing active Chrome `DevToolsActivePort`. Needs Chrome started with `--remote-debugging-port` if live user session takeover is wanted. |
| **Plugin Accounts (`list_plugin_accounts`)** | 0 connected | `UNAVAILABLE` | No external OAuth plugin accounts are currently signed in. |

## Official Documentation Verified Visually
- **Google Antigravity MCP:** `https://antigravity.google/docs/mcp` (`HTTP 200` — captured in `references/ref_antigravity_mcp.png`).
- **Google Antigravity Browser Use:** `https://antigravity.google/docs/browser` (`HTTP 200` — captured in `references/ref_antigravity_browser.png`).
- **Flutter Docs:** `https://docs.flutter.dev/` (`HTTP 200` — captured in `references/ref_flutter_dev.png`).
- **Google Stitch:** `https://stitch.withgoogle.com/` (`HTTP 200`, unauthenticated hydration shell — captured in `references/ref_stitch_google.png`).
