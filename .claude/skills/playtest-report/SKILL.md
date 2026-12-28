---
name: playtest-report
description: "Use after a feature lands or a human playtest: the feedback form, the Studio smoke test, summary and ticket format, severity scale. Not for code review (code-review-checklist). Phone checks: the name-only skill roblox-mobile-playtest."
---

# Playtest report

## 1. Feedback form (a web form feeding a sheet, or a chat template)
Fields, in order. Keep it under 3 minutes to fill in.
1. Name or nickname (text)
2. Device (phone / tablet / PC / console)
3. How long did you play? (under 5 min / 5 to 15 / 15 to 30 / over 30)
4. Did you understand what to do in the first minute? (yes / mostly / no) plus what confused you (text)
5. What was the most fun moment? (text)
6. What was boring or annoying? (text)
7. Did anything break? Describe what you did right before. (text)
8. Fun score 1 to 5, and would you play again tomorrow? (yes / maybe / no)
9. One thing you would add (text)
10. Screenshot or clip link (optional)

The QA agent reads the export (CSV) and writes the report.

## 2. Automated smoke test (Studio tools, run before every human playtest)
Write the steps from the design's core loop. The shape is always the same:
1. Start play, confirm no errors in the console output within 10 s.
2. Do the core action once (walk there with the `studio-test-movement` helper, interact) and confirm the reward shows on the HUD with a screen capture.
3. Spend the reward (open the shop, buy the cheapest thing) and confirm it applies and the balance drops.
4. Do the second loop step (the thing the reward unlocks).
5. Stop play, start again and confirm progress persisted. A local Studio place may not save data at all; if so, mark this step "needs a published test server" rather than pass.
6. Abuse pass: spam the interact key 50 times, buy with a zero balance, act on something from across the map (teleport the test character). Anything the server accepted is a **blocker** and goes to luau-reviewer.
Record: pass or fail per step, console errors (full text), screenshot paths.

### Roblox's Studio skills (#178)
The Studio MCP serves Roblox's own skills through `list_roblox_skills` and `get_roblox_skill`. Use these three:
- **Device check, every changed screen** (a must, see `ui-review` section 8): `rbx-device-simulator-lua` captures at the iPhone 14, iPad 10th gen, Xbox One and average Windows PC presets. The report links all four pictures.
- **Speed check, once per milestone:** `rbx-perf-profiling` on a full street (switch `streetLoadTest` in the dev place). Record the average, median, 95th percentile and worst CPU frame time, and the biggest work items. Flag any of our own scripts in the top items.
- **Scene check, once per milestone:** `rbx-scene-analysis` on a full street. Record triangles and draw calls at the worst view, instance counts, script memory, and anything unparented in our code (a leak). The skill's reference for 60 fps on most devices is about 800,000 triangles and 600 draw calls. The game's speed budget is `docs/playtests/speed-budget.md` (test phone: iPhone 12); check every report against it and add its "Speed" line. Until the iPhone 12 run gives real numbers, flag a rise of 25 percent or more since the last milestone, or a worst view over 200,000 triangles or 150 draw calls. On 2026-11-24 the worst view was about 186,000 triangles and 106 draw calls.

All three run on the PC, so the numbers are the PC's, not a phone's. Say so in the report. Speed on a real phone stays unproven: write that down, and do not ask the owner to run it.

Rules for every Studio test:
- Use an unsaved dev copy built from main. Never the real place window, and never save the test place.
- Never join live servers to test. Live players are not test subjects, and a tester's actions pollute the stats.
- Studio cannot fake touch or a real gamepad. Check phone-only and gamepad paths with the device emulator or by reading the code, and report what neither could show. Never ask the owner to try it (Derek, 2026-12-25).
- Never say a test passed until its result is in.
- Move the character only as the `studio-test-movement` skill says (path helper, never `character_navigation`, never held keys). Report every walk as reached, method and seconds. Wall and slab tests include a moving jump (A or D plus Space) as well as walking.

## 3. Report format (docs/playtests/YYYY-MM-DD.md)
```markdown
# Playtest YYYY-MM-DD: <build or branch>
Testers: N (devices). Session lengths: ... Fun score: avg x/5, "play again": y yes / z maybe / w no.
Automated smoke test: pass | fail (link to section)

## Summary (5 lines max)
What worked, what did not, the one thing to fix first.

## Bugs
## Balance
## Confusion
## Requests
(one ticket each, format below, ranked by impact on the core loop)

## Quotes
One sentence per tester that captures their experience.
```

## 4. Ticket format
```
### [SEV] Short title  (raised by N of M testers)
Owner: engineer | ui-designer | asset-artist | designer
Repro: 1. ... 2. ... 3. ...
Expected: ...
Actual: ...
Evidence: docs/playtests/evidence/YYYY-MM-DD-<n>.png, console line
Notes: hypothesis if you have one; never a fix.
```
Each ticket becomes a GitHub issue (the Task form) with its area label.

## 5. Severity scale
| Level | Meaning | Example |
|---|---|---|
| **blocker** | core loop cannot be completed, data loss, or an exploit works | progress resets on rejoin; an action works from 200 studs away |
| **major** | loop completes but a system is broken or clearly unfair | the shop charges but the upgrade never appears |
| **minor** | annoying, wrong, but playable | an NPC walks through a table |
| **cosmetic** | visual or copy only | a PH_ placeholder still visible (expected in a rough draft) |
Balance tickets use the same scale by effect on fun: "every tester quit at the second upgrade price" is major.

## 6. Counting rules
- A point raised by one tester is noted; by two or more it is a ticket; by half or more it goes to the top of its section.
- Separate "I did not understand X" (confusion, usually a UI or onboarding fix) from "X is boring" (balance or design).
- Quote testers, do not paraphrase into agreement with your own hypothesis.
- If the repo is public, never write a tester's username or user id in it.

## 7. Problems we keep catching (check every one, every pass)
Derek, 2026-12-03: "update qa skills file to list all the common issues we have been running into so it doesn't keep repeating". Each line below came back more than once (issue numbers in brackets). A review or QA pass is not done until each line that the change touches has been looked at. When a new kind of problem shows up twice, add it here in the same pull request that fixes it.

**Read from pictures (Derek's rule, 2026-12-03: a young child who can't read yet must be able to follow it)**
- Every step, button, reward, bonus and offer has a picture or icon that says it without the words (1587, 1122, 1024, 1034). There are no blank or missing images, and no two different items share one picture.
- The next thing to do is pointed at in the world (an arrow, a trail or a moving finger), not only on a button (1231, 1227, 1583, 1521). A pointer goes away once the player starts, and it never comes back after the tutorial (1383).

**Text and fit on phones (iPhone 7, a small phone held sideways, iPad mini)**
- Words never stick out of a bubble, pill, button or card, and are never cut off (1586, 1182, 1150, 1365, 1172, 1462). Check the longest name and the biggest number.
- No outline so heavy that letter holes turn into blots (1520), and no edge drawn round the letters instead of the box (1460).
- Plain short words (1027, 1445). "Take", not "Take cat to the tub".

**Clutter and overlap**
- On a phone the HUD stays small and grouped, and nothing covers the jump button, the thumb zone, the counter or another panel (1575, 1321, 1166, 1038, 1289, 1464, 1293).
- Nothing opens by itself over what the player is doing (1210, 1280), and no card sits over a moment the player should watch (1175, 1292).
- Notices sit top middle, short, one at a time, never over the player's head (1513, 1385).

**Buttons and taps**
- A button never goes see-through, grey or untappable while its offer is open, and never disappears from its spot (1578, 1510, 1371).
- Taps are at least 44 real px. A fast second tap never buys twice (1234). A button that opens a window never opens an empty one (1235, 1205).
- Light on light on light is not allowed: each layer stands apart with a fill step or an ink edge (1502, 1029, 1096, 1461, 1463). Round bars keep round ends (1065).

**Customers, cats and helpers (watch them move, not only the code)**
- They stay in one piece: no legs, head, arms or eyes drifting off the body (1579, 1390, 1240, 1242, 1062, 1086).
- They face where they walk, step on their own legs, and never slide, glide, jump or snap in one frame (1507, 1522, 1309, 1343, 1429, 1269).
- Size and place are right: a carried or tubbed cat stays its size (1266, 1296); nothing sits inside a head or a cat (1322, 1307); nothing hovers or sinks between animations (1516); a cat in a carrier is not doubled (1475).
- Idle poses move as in Cat Cafe, not held stiff (1528, 1139, 1277). Z's sit above the head (1384). No hitch in the first second on a new server (1526).

**Wash steps**
- The step's thing is easy to see: nothing hides it (water over claws 1512, bubbles in front of the face 1275, a bow lost in a corner 1521), and foam sits on the cat (1245).
- No leftover from the last wash for a frame (1229, 1317). The mud side turns only when asked (1265).

**First minute**
- One thing at a time on screen, a clear pointer to it, no tip card on top (1230, 1226). No prompt for a feature that is switched off (1228). Pictures are loaded before they show (1183).

**Money screens (rules 9 and 10)**
- Odds are shown before any paid random item. There are no hurry words. The Starter Pack clock is true and per player. A struck price is a real price.

**Saves, servers and speed**
- An older server never erases save fields it doesn't know (1469). A publish keeps both old and new servers safe (1447).
- Watch the part count and memory on a full street (1432, 1329, 1490).

**Sound**
- Every important action has one soft sound and no doubles (1449, 1547, 1548). Window and wash screens play no shop sounds (1268).

**How to check:** the dev-state UI gate (`prepush.sh --screens` runs it; report at `/tmp/uigate-devstate/index.html`) covers fit, contrast and tap size at the phone sizes. Motion, the world and the first minute need eyes on dev or Studio, never Derek's. Studio check: run it in your own Remote Control session on the PC. Ask the thread using Studio first, one at a time. Sync-Agent only matches the Studio copy.
