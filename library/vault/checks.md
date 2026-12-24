---
name: checks
description: The one checklist built from recurring issues. Authors run it before a PR; Review-QA runs it on every PR.
tags: [vault, checks]
---
# Checks from recurring issues

Run the lines for your kind of work. **fail** means Review-QA writes CHANGES NEEDED on a miss; **should** means it is a should-fix. **note** is not a check: it says what not to ask for. Each line links its page (why, past cases).

A line that ends with **Scripted** is caught by the script it names (issue 3257): `prepush.sh` and the pull request check run it, and a miss fails there with the fix in the message. Still read the rest of such a line: a script catches only the part it says.

## Every PR
- [ ] **fail** Merge newest main right before asking for review; GitHub shows no conflict. Touching a hot file (`Remotes.luau`, toast or HUD modules, `LiveFlags.luau`, `SaveSchema.luau`, `DataService.luau`, the GDD): check open PRs that touch it first. [merge-conflicts-hot-files](recurring/merge-conflicts-hot-files.md) **Scripted** in part: `prepush.sh` merges main and stops on a conflict; the open PR look is yours.
- [ ] **fail** `git diff --stat` against the merge base: no scratch or `tmp-` files, no vendored files, no file cut off mid line (each changed file ends the way its kind should). [stray-or-cut-files](recurring/stray-or-cut-files.md) **Scripted:** `games/clean-a-cat/tools/vault-checks.sh` (scratch names, any `Vendor/` change, a code file with no newline at its end or a Luau file ending in a comment); a block pasted twice is yours.
- [ ] **fail** Nothing in the change goes against a dated call on the [preferences](README.md#preferences) pages for its area (the README table says which pages). The verdict quotes the line that was missed. A call that no longer fits is Derek's to change, not the PR's: tell the coordinator.
- [ ] **fail** No secret, player name, user id, player note, sales number or money figure in the diff, PR body, issue comment or an Actions log the change prints. [public-repo-leaks](recurring/public-repo-leaks.md)

## Code (gameplay, ui, motion-fx)
- [ ] **fail** New feature behind a new switch file in `src/shared/LiveFlagSwitches/`, off by default, with its go-live line `docs/growth/go-live/<key>.md` and a code-map line; any first-session or tutorial change too, even one line; closed lists (`LiveFlags.luau` KEYS) not edited. [switch-rules-missed](recurring/switch-rules-missed.md) **Scripted** in part: `games/clean-a-cat/tools/vault-checks.sh` fails a new switch file with no go-live line or no code-map line naming its key, and a key added to the closed lists; whether a change needs a switch at all is yours.
- [ ] **should** With the switch off, the new code does no work (no walks over PlayerGui, no signal hooks, no loops). [off-switch-still-costs](recurring/off-switch-still-costs.md)
- [ ] **fail** A new state field or function: grep every hop from server to screen (service, snapshot, remote, controller, UI) and every caller. [state-not-carried](recurring/state-not-carried.md)
- [ ] **should** A bug fix: the PR names the test or gate scene that failed before the fix and passes with it, both runs done (switch off then on, or the change taken out then put back). When code cannot show the bug (Studio only, a device, timing), the PR says so and how it was checked instead. [fix-did-not-hold](recurring/fix-did-not-hold.md)
- [ ] **should** A repeat ask (the Owner's words say "still" or "again", or the issue names an earlier fix): the PR names that earlier issue and PR, says why its fix did not show in the running game, and its test starts from Derek's report and fails without the new change. Skill `root-cause` is the order of work. [fix-did-not-hold](recurring/fix-did-not-hold.md)
- [ ] **fail** A fix for a thing that exists more than once (each plot model, an empty and an owned spa, every build and tier, both towns, windows that share a part) is made in every copy: the PR lists the copies it searched for. [fix-did-not-hold](recurring/fix-did-not-hold.md)
- [ ] **fail** A new save field is its own top-level key in `SaveSchema.luau`, never a new key inside a table that a `clean` function rebuilds: a server one build older wipes it. The PR says what that older server does with the field. [save-mark-in-cleaned-table](recurring/save-mark-in-cleaned-table.md)

## UI, effects, customer motion
- [ ] **fail** `bash games/clean-a-cat/tools/prepush.sh --screens` (or `--full`) passed on the pushed head, noted in the PR body (issue 3702). [full-check-missing](recurring/full-check-missing.md)
- [ ] **fail** A new window, card or full screen has a UI gate scene (`tools/cloudcheck/uigate-scenes/<Name>.luau`) at phone, tablet and desktop. [new-screen-no-gate-scene](recurring/new-screen-no-gate-scene.md) **Scripted** in part: `games/clean-a-cat/tools/vault-checks.sh` fails a new file under `src/client/UI/` when the change touches no scene file; that the scene draws all three sizes with real data is yours.
- [ ] **note** A gate scene needs no `close` for switches: `uigate.mjs` puts every switch back after each scene file and after each scene in `uigate-scenes.luau` (issues 2855, 3822). Never send a PR back for a missing switch close. [gate-scene-switch-leak](recurring/gate-scene-switch-leak.md) **Scripted:** proven by `tools/cloudcheck/uigate-switch-test.mjs` on every PR.
- [ ] **fail** Nothing overlaps, clips or cuts off at the smallest phone (iPhone 7 size), with the chat open, in landscape; tap targets 44 px or more. [phone-overlap-and-clipping](recurring/phone-overlap-and-clipping.md) **Scripted** in part: the UI gate (`tools/cloudcheck/uigate.mjs`, in `prepush.sh --full` and nightly) checks what the scenes draw; chat open and anything no scene draws are yours.
- [ ] **fail** On a phone a window is centred, fills most of the screen, cuts nothing at the sides and keeps one frame size on every tab and toggle (no resize, stretch or flash). [menus-not-filling-phone](recurring/menus-not-filling-phone.md)
- [ ] **fail** No window, card or pop-up opens by itself; nothing new covers play or a full-screen menu (warnings and purchase confirmations only). News a small mark can carry (an arrival, a gift) gets a gentle mark over the thing, never a pop-up, and no big or aggressive "!". [menu-opens-by-itself](recurring/menu-opens-by-itself.md)
- [ ] **fail** A wash step shows in the side task list alone (picture, word, tick), the same form on every device and step; nothing new puts a step word or picture at the top centre. [wash-loop](preferences/wash-loop.md)
- [ ] **fail** Opening, closing or redrawing a window or HUD piece over and over leaves nothing behind that keeps growing: no connection on a box that stays, no endless tween on a destroyed piece, no second tick loop. [menus-slow-over-time](recurring/menus-slow-over-time.md) **Scripted:** `tools/cloudcheck/leakcheck.mjs` (issue 4031).
- [ ] **fail** The window's first visible frame is the finished window: no pictures, icons or rows popping in after it shows, no hitch on the first open. [window-loads-in-view](recurring/window-loads-in-view.md) Tool coming: issue 3594.
- [ ] **fail** No big empty band in a window on any tab or gated size; content, not padding, fills the room. [window-empty-space](recurring/window-empty-space.md) UI gate `emptyspace` fails it at dev sizes (issue 3646); fill the room with UI/RoomFill (spread, note, Window.fillSpare), allow-list only with a reason.
- [ ] **fail** Every button, number, badge and reward says what it is from its picture and a short word; rewards say what, how many and the chance; the thing that opens the rest of a window is a button with a word; a currency window shows the balance top right; lower sections (pity, shop, results) each have a titled card; an odds page is dark words on white cards. Run skill `ui-review` section 11 on gate pictures. [unclear-menu-parts](recurring/unclear-menu-parts.md)
- [ ] **fail** Claim, Open and Buy change the card the frame they are tapped (server still decides); no tap is lost. [tap-answers-late](recurring/tap-answers-late.md)
- [ ] **fail** One tap, one pop-up: a claim, landing or grant shows its prize once, and the thing given does not announce itself again. A button with a Robux price opens the Roblox buy prompt at once; our own card comes only from an info button. [pop-up-shown-twice](recurring/pop-up-shown-twice.md)
- [ ] **fail** An on-screen button tied to a world thing shows only within a few steps (about 7 studs, flat) and hides a little further. [world-button-reach](recurring/world-button-reach.md)
- [ ] **should** A claim button sits on its card (no row of its own), reward pictures fill their cards, no button is the colour of the panel under it, a locked row shows why. [window-parts](preferences/window-parts.md)
- [ ] **should** No new HUD button when an existing menu can hold it; exactly one way into each screen. [hud-clutter](recurring/hud-clutter.md)
- [ ] **fail** Every action, reward and bonus has a picture; text is short and goes with the picture, never alone. [text-only-for-kids](recurring/text-only-for-kids.md)
- [ ] **should** Outlined text has no letter holes (outline inside, `UIStroke` on the text, not the button border); white text on a light button gets an outline. [letter-holes-and-contrast](recurring/letter-holes-and-contrast.md)

## Wash loop, guides, world (gameplay, effects, models)
- [ ] **fail** A wash step is done by the player's own hand and answers at once; a guide arrow or highlight changes the same moment its target does; the cat stays in view between steps. [wash-loop](preferences/wash-loop.md)
- [ ] **fail** In the scrub the cat turns to show mud on another side once no mud the player can see is left in front: a change to the turn rules keeps `tests/specs/TurnSureRules.spec.luau` green (no turn of nothing, mud under the water or faded never holds him while plain mud is left elsewhere, no turn under the sponge). Said twice (2026-12-21, 2026-12-22). [wash-loop](preferences/wash-loop.md)
- [ ] **fail** A screen button for a world thing (Take on a counter cat) shows only a few steps from it, measured along the floor, and goes when the player steps away; none from the tub or the door. [button-shows-from-afar](recurring/button-shows-from-afar.md)
- [ ] **should** A new prop, board or stand is not in a walkway and clips through nothing; no sign or mark is repeated on every plot. [world-and-town](preferences/world-and-town.md)
- [ ] **fail** A new or changed station has a sign and a ring; its window opens on walk-up (with a cat waiting at the door) and closes on walk-off, tried in a play test or the walk-up harness. [station-ring-broken](recurring/station-ring-broken.md) Tool coming: issue 3593.
- [ ] **fail** No scene camera (build finish, Spa Level) inside or pressed against a wall, ceiling or decor, on any build, side or screen; a camera spot is tested before it is used (`Effects/SceneView.pick`) and a new scene with a camera gets a case in the scene check. [camera-in-walls](recurring/camera-in-walls.md) **Scripted:** `tools/cloudcheck/scenecheck.mjs` on every PR and in `prepush.sh` (issue 3944).

## Models, pictures, store art
- [ ] **fail** `bash library/areas/review-qa/tools/pr_qa.sh <N>` ends `pr_qa: PASS`; nothing floats, sinks or z-fights; Blender skill package used and named on the issue. [floating-model-parts](recurring/floating-model-parts.md) **Scripted:** `pr_qa.sh` is the script; run it.
- [ ] **fail** Every new picture is uploaded group owned, gated, and seen loading on dev (no emoji stand-in, no blank) after the upload and Use permission grant. [blank-or-emoji-pictures](recurring/blank-or-emoji-pictures.md)

## Store, prices, live
- [ ] **fail** New passes and products are made off sale until their id is on main, published and the switch is on; `store-setup` sale-prices always runs with `only`. [store-sale-mistakes](recurring/store-sale-mistakes.md)
- [ ] **fail** No other game's name, character or look in the title, description, tags, thumbnails or ads (original IP; plain words only).

## Threads (coordinator and every thread)
- [ ] **fail** Wrote to the shared folder: `ls /mnt/project-files/` shows only `CLAUDE.md`, `work`, `decisions`, `references`, `inbox`, `tools`, `notes`, `archive`, `uploads`; your files are in `work/<issue>-<name>/`. [shared-folder-top-level](recurring/shared-folder-top-level.md)
- [ ] Before ending a turn: no planned step left, PR opened ready for review, issue says where it stands. [threads-stop-early](recurring/threads-stop-early.md)
