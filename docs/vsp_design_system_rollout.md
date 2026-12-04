# VSP design system: pilot rules and release evidence

The Android demo and production variants share this Flutter UI. Project identity,
callback schemes, and data sources must remain isolated. Never copy demo fixtures
into the production target to make a comparison pass.

## Design rules
- Charcoal is the default canvas, surface, and elevated layer. Use spacing and
  surface tone before adding borders or wrapping another section in a card.
- `#9FDF02` identifies the primary action or active selection. Ordinary values
  and decorative icons are neutral. On the owner finance card the primary action
  is Withdraw, not the collected amount. Semantic warnings use a label or icon
  as well as color. Reserve ambient glow for home; shield colors belong in artwork.
- Use the 4/8/12/16/24/32 rhythm and canonical radius, accessibility, motion,
  and semantic roles. The original token names are compatibility aliases, not
  a second design system. New patterns use the canonical token classes directly.
- Player booking emphasizes available time and current selection; owner
  operations emphasize amount and next action; team views emphasize progress.
  Reuse primitives without making their information hierarchy identical.

## What this revision verifies
- `node scripts/vsp_design_inventory.mjs --check` blocks raw style literals in
  seven migrated patterns. The default report inventories legacy patterns; their
  presence is not an approved visual exception. This lexical check is not a
  substitute for rendered review or a whole-app compliance pass.
- The widget suite exercises the three targeted surfaces in Arabic and English,
  narrow layout, enlarged text, and controls in multiple states. It covers
  components, not whole app screen captures, and does not issue a payout.
- The six earned tiers use the same distinct artwork as the design demo and
  one rendering component across ranking, team surfaces and challenge results.
  Unranked is a separate visual state, not a seventh tier. An asset contract
  verifies the artwork and bounds, and rendering tests cover different sizes,
  states, and direction. Shield colors stay inside artwork.
- Finance action wiring, booking rules, data providers and settlement behavior
  are unchanged. Do not infer that the cash-reward policy is active.

## What still gates a shared release
- Use sanitized paired fixtures to capture full screens in Arabic and English
  on both Android variants. Verify booked/unavailable/selected booking states,
  unavailable and available finance actions, and teams with and without history.
- Extend the gate screen by screen for Player Home and booking, Owner Home
  (both tabs), teams, shields, standings, tournaments, auth, and shared
  empty/loading/error states. Inspect 320/390/430 logical pixels, large text,
  focus order, reduced motion, contrast, and real long Arabic content.
- Add whole-screen before/after evidence before declaring the visual rollout
  complete. Keep iOS, provider integration, and release approvals separate.
