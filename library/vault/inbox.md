---
name: inbox
description: What the nightly vault run found that needs a person's judgment. Review-QA empties it into pages.
tags: [vault, inbox]
---
# Vault inbox

The nightly vault run (`.github/workflows/vault-nightly.yml`, issue 2918) writes below the marker: Review-QA verdicts no page matches, Derek's quoted calls from new issues that are not in the vault yet, and dated memory lines not in it yet. Everything certain (a verdict that matches a page) it adds to that page's Seen line itself.

**Who empties it:** Review-QA, in its next status PR. For each line: a lasting call gets one dated line on its [preferences](README.md#preferences) page; a verdict reason seen twice gets a page and a [checks](checks.md) line; a one-off is dropped. Then delete the lines below the marker (keep the marker). The run rewrites this part every night, so a line still here the next night is still waiting.

Back to [vault home](README.md)

<!-- nightly -->
Vault nightly report since 2026-12-09T20:07:03Z (issue 2918).

**Owner's words not yet in the vault** (add a dated line to the preferences page if lasting):
- Issue 2839 -> `game-and-store`: "for the 3 possible helper tub locations move around tub locations and stuff don't want them just sitting i'm the back ideally make it in line with the rest of tubs" (Derek, 2026-12-10 11:40 AM ET)
- Issue 2826 -> `models-and-art`: "make the roof start at the rim maybe like the little white/blue and white/gold parts are not even needed they feel like a roof extension thats pointless" (Derek, 2026-12-10)
- Issue 2823 -> `models-and-art`: "send a picture of the current roofs of spa still looks a little odd maybe to high not sure" (Derek, 2026-12-10)
- Issue 2780 -> `game-and-store`: "make an issue to show starter cat pack again and restart timer after resetting save" (Derek, 2026-12-10 7:35 AM ET)
- Issue 2774 -> `ui-and-look`: "honestly the foam part of the wash still looks pretty bad" (Derek, 2026-12-10 7:25 AM ET)
- Issue 2734 -> `ui-and-look`: "the menu's feel like you can't see enough on mobile without scrolling which shouldnt be the case make them take more up of the screen" (Derek, 2026-12-09 9:26 PM ET)
- Issue 2713 -> `ui-and-look`: "ui is very cluttered still and stuff overlapping in top right fix it and go through images i sent from other games and clean small dark clean looking ui symbols" (Derek, 2026-12-09 9:22 PM ET)
- Issue 2711 -> `ui-and-look`: "the menu's feel like you can't see enough on mobile without scrolling which shouldnt be the case make them take more up of the screen" (Derek, 2026-12-09 9:26 PM ET)
- Issue 2709 -> `ui-and-look`: "honestly for index maybe make it a scroll down to scroll through raritys instead of tabs on top of the tabs already at the top as it feels cramped and cluttered" (Derek, 2026-12-09 9:24 PM ET)
- Issue 2685 -> `game-and-store`: "can add them now its no problem the event is more an unofficial start for the christmas stuff already in the game, I want to make sure everything works now so add it" (Derek, 2026-12-09 7:03 PM ET)

**Dated memory lines not yet in the vault** (memory copy, library/memory/):
- `creator-hub-settings`: 2026-12-09 state, live and dev: Desktop, Mobile, Tablet, Console on, VR off; private servers off. Later 2026-12-09: private servers ON in live at 10 Robux per month (Derek set it; issue 2058).
- `derek-calls`: 2026-12-09 5:15 AM: queue sat idle overnight with ~40 open issues; Derek: finish and clear all, never let the queue go idle again. On every wake, if open issues exist and areas are free, start the next threads (no waiting for a batch to settle).
- `derek-calls`: QUEUE 2026-12-09 5:20 AM (running: gameplay G1 2418+2341, ui U1 2258+2426+2329+2322, tools 2131, growth 2306; Review-QA on PRs 2272, 2301, 2430, 2281). Next gameplay in order: G2 2434, (G3 2243 done, PR 2444; design follow-up: catpass.md levels 9/21 text), G4 2146+2119 (simple). Next ui in order (on
- `derek-calls`: 2026-12-09 6:40 AM: Derek wants issues worked in parallel. Shared test files (e.g. uigate-scenes.luau) are NOT a reason to serialize; only same feature files. Each thread merges newest main before review.
- `derek-calls`: LOOK RULE (Derek 2026-12-09 6:44 AM): every model, UI design or look issue must be clean, and its issue and thread instructions must point to the Blender skill package (the elect4eo Blender skills) plus any other modeling/UI skills and tools needed. Coordinator adds this to every such thread's instr
- `derek-calls`: UI THEME (Derek 2026-12-09 12 PM): never use the pure purple window design again (clashes). Moving to white and pink (dark and pink was the other option). Volume sliders default 50%. Private servers 10 Robux/month (Derek set). Windows close on tap outside.
- `derek-calls`: 2026-12-09 1:12 PM: Derek OKed live: paid switches + cleanFunnels (crates excluded per my rec), Play gifts payout up, warmTheme, Every Pass, "whatever needed for live". Still NO group announcement and NO ads.
- `derek-calls`: Dirt (Derek 2026-12-09): dirty to clean is the core hook in ads and game. Cats must look clearly dirty, and mud must take real scrubbing, never clear instantly. Issue 2600, PR 2643 (switches grimeCoat, scrubGrit).
- `how-we-work`: CI since PR 2098: PRs and main pushes run the quick set; UI gate, line checks and map check run nightly (or check.yml by hand with input commit=<sha>). A live publish needs artifact full-check-passed-<sha>, so run that hand check on the sha Derek tested before live. The artifact was never saved unti
- `how-we-work`: Badges (PR 2141): badges.yml makes them via Open Cloud, free slots only (5 per experience per UTC day, cost 0 sent so Roblox refuses instead of charging). Dev runs daily by itself; live by hand with Derek's words. Key needs scope legacy-universe.badge:manage-and-spend-robux. Checked 2026-12-09 (badg
- `how-we-work`: Auto-mode refuses arming for a PR's own author and for a thread that did not open it. Derek said yes on 2026-12-07 ("yes ship it") to auto-merge without him: PR 2013 added a rule in .github/scripts/automerge.sh, so a gate PR from any Review-QA branch (PR 2100, by prefix) that only adds lines to uplo
- `how-we-work`: 4x Coins (issue 2368, PR 2427): dev pass made 2026-12-09 by store-setup at 79, id 2114591305 (not yet in Passes.luau). The id goes in only with its picture's upload id (BuyPictures.spec fails a pass with an id but no picture). Live pass not made: needs Derek's words.
- `how-we-work`: Look rule (Derek 2026-12-09, issue 2454): every model, UI, vfx or design issue lists its look skills under Read first: the elect4eo Blender skills repo (installed as blender-* skills), asset-pipeline, ui-review, roblox-gui etc. The triager always fills it; Derek should never need to repeat it.
- `later`: Badges (issue 2146 closed by Derek's call 2026-12-09): 5 of 10 dev badges made; the last 5 need the next daily free slots (badges.yml, after 00:00 UTC). Live has no badges yet. Make them later when convenient; no issue kept open.
- `later`: 2637 Snow Crate: spec PR 2675 done 2026-12-09 (Derek "get them done"); ships with the event behind snowCrate. Build issues 2672 model (first), 2673 gameplay, 2674 ui.
- `project-memory`: [later](later.md): parked work with start dates. Derek 2026-12-09: save later info to files, resolve threads, never leave idle threads or issues as reminders.

