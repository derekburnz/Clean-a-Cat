# Test plan: issue 1752, tap the right tool on the side table (switch `pickTool`)

For Gameplay-Engineer (building it, claimed 2026-12-06) and Sync-Agent (runs the Studio part). Written by Review-QA-Agent, 2026-12-06, from Design-Agent's spec on the issue (comment of 2026-12-06 11:47 UTC). Skill: `playtest-report`. Review-QA reviews the PR at its exact head; this plan is what that review and Sync's run check.

## A. What the PR must carry (checked in review, no Studio)
1. `pickTool` in `LiveFlags.KEYS` and `LiveFlags.OFF_BY_DEFAULT`. It changes the first wash, so it is off by default with no exception (CLAUDE.md rule 16, Working-Rules 6). Its off path leaves today's wash exactly as it is.
2. If a tool pick goes to the server (a remote), the handler has type, step-state and ownership checks and a rate limit through `NetService.on` (skill `remote-security-checklist`). The server, not the client, decides whether the step's bar may start and when the step's score clock starts. A wrong-tool tap costs nothing on the server.
3. Wash score: the step clock starts at the pick (spec point 5). A pure spec shows a wash with a slow pick scores the same stars as one with an instant pick.
4. Pure rules (which tool a step wants, the 4 s idle hint, the right/wrong answer) live in a shared rules module with a spec, in the style of `WashMeter` and `BowTableRules`.
5. Helpers' washes do not use it (spec point 7): a search shows the helper path never calls the pick.
6. No save shape change expected. If there is one, the PR's first line says so and answers what an older server does with it.
7. Picture-only cues: glow, bob, wiggle, the paw. No new words on screen (Derek's rule for little kids).
8. A UI gate scene for the phone tray row (spec point 8), clean at every phone size including smallphonedev, with 44 px targets.
9. Effects follow the counts in `docs/vfx/clean-a-cat/effects-list.md`; glow and wiggle run on the client only; Reduced Motion: no bob or wiggle, a still highlight instead.

## B. Studio run for Sync-Agent (dev place built from the PR's merge, never saved; move only with `_G.qaWalkNamed`)
Run once with `pickTool` on and once off. Each step: pass or fail, Output errors in full, a capture.

| # | Steps | Pass when |
|---|---|---|
| 1 | Switch off. Do one full wash (every step in `WashMeter.STEPS`). | Wash is exactly as on main: no table glow, the bar starts at once, same stars as before. |
| 2 | Switch on, fresh save. Walk to the tub, start the first wash (Suds teaching). | First step's tool glows gold on the side table and bobs once; the others are dimmer; the guiding paw already points at it (spec point 6). Scrubbing the cat before a pick does nothing. |
| 3 | Tap the glowing tool. | It goes to the hand; the HeldTool picture in the tray grows for a moment; the step's bar starts only now. |
| 4 | At the next step, tap a wrong tool first. | That tool wiggles side to side, the right one glows brighter. No fail sound, no lost star, no words. Then tap the right one: step goes on as in 3. |
| 5 | At the next step, do nothing for 5 s. | At about 4 s the paw points at the right tool. It never picks it by itself. |
| 6 | Finish the wash, slow picks on purpose (wait 3 s before each pick). | Stars equal a wash with quick picks (score clock starts at the pick). The whole wash is about 1 s longer a step, not more. |
| 7 | Second wash on the same save. | No paw at the start (taught once); the paw only after 4 s idle. |
| 8 | Phone sizes in the device emulator (iPhone 7 sideways, a small phone, iPad mini), wash view. | Each tool is at least 44 px. If the table is off screen, the tools show as a row in the tray with the same glow and wiggle. Nothing covers the jump button, the step line or the cat. |
| 9 | Hire or watch a helper wash. | The helper washes as today, no pick step, no glow on the player's table. |
| 10 | Reduced Motion on. | No bob or wiggle; the right tool still stands out with a still highlight. |
| 11 | Abuse pass: tap tools 50 times fast; tap during the bow and the picture steps; leave the tub mid-step and come back. | No error, no double step, no bar start without the right pick, no stuck glow after leaving. |
| 12 | End of run. | Output shows no new errors or warnings. |

## C. Problems we keep catching (playtest-report section 7) that this touches
- Read from pictures: the next tool is pointed at in the world, and the pointer goes away once the player picks.
- Clutter: the glow and tray row never sit over the cat or the step's thing (1512, 1275).
- Buttons and taps: 44 px, a fast second tap never counts twice.
- Wash steps: no leftover glow from the last wash for a frame (1229, 1317).
- First minute: one thing at a time, no tip card on top of the table.

## D. Out of scope here
Step order (1721), the paw carrying the tool (1719) and the tool pictures (1718) have their own issues. If those land first, re-run rows 2 to 5 with them on.
