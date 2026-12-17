---
name: game-rules
description: Derek's game calls: UI rules and theme, dirt hook, pass prices, maturity
---

- UI RULES (Derek 2026-12-09 9:37 PM): Settings stays a gear icon top right like most games. For pick-one choices (e.g. HUD size, songs), use dropdown menus with text options, NOT rows of little picture boxes (shared UI/Dropdown and ui CONTEXT rule, issue 2716, PR 2727, switch settingsDropdowns). HUD: fewer buttons, group related menus, exactly one way into each screen. Small dark clean HUD icons. Bells not in the money display (small gentle side pop up; total in event shop). No Plus perks button. Menus use more of the phone screen.
- UI THEME (Derek 2026-12-09 12 PM): never use the pure purple window design again (clashes). Moving to white and pink (dark and pink was the other option). Volume sliders default 50%. Private servers 10 Robux/month (Derek set). Windows close on tap outside.
- 2026-12-09 1:12 PM: Derek OKed live: paid switches + cleanFunnels (crates excluded per my rec), Play gifts payout up, warmTheme, Every Pass, "whatever needed for live". Still NO group announcement and NO ads.
- Dirt (Derek 2026-12-09): dirty to clean is the core hook in ads and game. Cats must look clearly dirty, and mud must take real scrubbing, never clear instantly. Issue 2600, PR 2643 (switches grimeCoat, scrubGrit).
- Little kids play: every UI must make sense from pictures alone. Clarified 2026-12-09: that does NOT mean no text; use short clear text with pictures (e.g. station name signs).
- Roblox-Game-Template will be open sourced: nothing tied to Clean a Cat, Creampuff Games, ids or accounts.
- Cat-Cafe repo (github.com/derekburnz/Cat-Cafe) and its library are Derek's own game and models: copy designs, models, UI, leaderboards, text outline, environment from it freely whenever it did it well (Derek 2026-12-08 4:52 PM). Models and environment must be top quality; no floating blocky cats. Model work MUST use the Blender skill package; start model threads at higher quality (effort high) (Derek 4:52 PM, models are a main focus).
- Pass prices (Derek 2026-12-10, issue 2689, PR 2690): clean amounts only, no odd numbers. Regular/sale: 2x 25/5, 3x 50/20, 4x 100/50, Golden Sponge 99/25, others half (299/149, 199/99); Every Pass 399 (must stay under all passes on sale). Sale tag shows the real % off. Always pass `only` to store-setup sale-prices, or CatPass and products get halved.
- Maturity label is Minimal. Re-answer the questionnaire after adding trading, photo or media sharing, voice, generative AI or crude humor. Any new paid random item uses the PolicyService gate (CrateShopService.readPolicy).
- CORE LOOP (Derek 2026-12-15 6:51 AM): the fun part (the wash loop) must be the most polished, frictionless experience; iterate rounds as much as needed. Thread "Polish the core wash loop" leads it.
