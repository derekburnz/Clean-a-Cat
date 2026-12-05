# Review-QA handoff (2026-12-04, 4:35 PM ET, final for this project)

Read this file and `Review QA Agent.md` beside it, and you can take over the role cold. The game repo's `CLAUDE.md` and `library/Working-Rules.md` come first, as always. The day-by-day log up to now is in `archive/handoff-2026-12-01.md`.

## 1. What I am doing right now
- **Final state (12-04, 6:20 PM ET):** no open PRs. 1713 and 1730 merged. Gameplay's remaining saved fixes (tip line fixes, the boardFade follow-up, switch notes) were not opened; see step 2 below.
- **Wind-down for the project move (12-04, 4:30 PM ET):** Derek is near his usage limit. No new issues; only PRs already open and near done get reviewed. This handoff is final for this project.
- **The PR queue:** empty. 1713 (Gameplay, part of 1598: day line below the wash step line, More tray captions apart) passed at `7136cbc` and merged 12-04 4:31 PM ET; its Sync test was sent (step 1 below).
- **Merged today after 11:40 AM ET:** 1708 checkinTap (Sync passed it on new and old saves), 1709, 1710 and 1712 (the Brush, Smell and PawHand pictures, passed and allow-listed), 1711 boardFade (Sync passed all 5 steps), Library 44.
- **Pictures:** every wash tool picture and PawHand is gated, allow-listed and uploaded (PawHand id 118978981681317). Gameplay wires all five into `Icons.IMAGES` in one PR.
- **My claim:** issue 1448, the policy review before go-live. The report is `reports/policy-review-1448.md`. Everything sold was OK on 2026-12-01. Two items say "verify": check them against Roblox's live policy pages in launch week. The issue also carries `needs-owner`, because Derek sets the maturity label and age questionnaire.
- **Last full sweep (12-04 morning):** in short:
  - **Launch-critical:** 1579 customers (priority 1), 1595 counter cats (priority 2), 1604 first minute, 1583 first-meeting pointer, 1598 phone overlaps, 1605 wash view, 1490 street triangles.
  - **Not blocking:** 1581 guide quest side panel (Design), 1654 supply pictures (Model).
  - **Parked:** 1573, 1542, 1437.

## 2. What waits on Derek
- **1236:** a Robux purchase test on dev (products, crate odds, save after buying).
- **1448:** maturity label and questionnaire, plus the two "verify" policy items.
- **1450:** go-live checklist dry run on dev.
- **1451:** returning-player check over several days.
- **1442:** read the dev funnel for the first minute.
- **1490:** the triangle budget call for the full street.
- **1322:** a Studio look at the helper's loaf.
- **Screen control on the PC:** Sync's new-save checks for calmStart (1604) and firstPointer (1583) need Derek's screen.
- **Go-live:** no switch goes on in live, and nothing publishes to live, without Derek's own words.

## 2a. Derek's notes filed at the move (2026-12-04, 5:40 to 6:20 PM ET): suggested order
All of these are filed on GitHub, quoting Derek's words, and none has started. Each needs a LiveFlags switch, off by default, where it changes the game. Suggested order: bugs and first-minute clarity first, then the wash loop, then progression and rewards, then layout and polish, then new features.

1. **Bugs:**
   - 1729: carried spa cats flash into the wash scene.
   - 1734: a cat picked up off the counter flies across the room into the hands. ("spudds" is read as Suds, a guess.)
   - 1750: 5 stars shown but "+7". The fix direction is #/5 plus a separate bonus.
   - 1578: reopened. The Starter Pack still greys out at random.
   - 1749: cats and bows show at inconsistent sizes.
   - 1745: the build finish moment is missing on dev. Check its switch first.
   - 1733: for now, a finished cat poofs out of the tub.
2. **Less UI while washing, and calmer screens:**
   - 1735: hide the day banner during a wash. This replaces 1713's move-below.
   - 1736: the day banner restyle, sitting higher, no flashing, and a 15-minute event with a 5-minute surprise countdown. Check the numbers and rule 10.
   - 1741: important notices shown nearer the middle, with an optional calm second builder pass offer. Derek sets the price.
   - 1717: the Cat Hotel prompt. Try first: a tap opens the build menu with the building highlighted.
   - 1755: skip a build's wait with Robux, with no world bubbles.
   - 1740: remove the Builds board.
   - 1756: the spa layout. Remove the Tools wall, use a helper-size tub, move the helpers, and drop the floating tub label.
3. **The wash loop:**
   - 1721: research, then reorder to clean, soap, rinse, brush, bow, picture.
   - 1719: the paw carries the tool (sponge, soap bar and the rest).
   - 1720: the bow sits on a side table.
   - 1752: tap the right tool on the table at each step. This is a "maybe".
   - 1731: brush parts shine when done. This is a "maybe".
   - 1726: soap foam builds up on the cat.
   - 1732: short claws and a friendly trimmer.
   - 1722: the photo print comes out a little faster.
   - 1727: starter tools take longer and turn the cat more.
   - 1751: 5 stars hard to earn, shown as #/5.
   - 1728: rarer cats come more often and have extra steps. Keep odds true (rule 9).
4. **Customers and cats:**
   - 1723: walk around others when joining and leaving.
   - 1725: a smoother step-down of the line.
   - 1724: tell waiting cats apart, and show rarity at a glance. "On the counter" is a guess.
5. **Progression and rewards:**
   - 1746: the next goal banner, with smaller steps.
   - 1737: Check-in rewards bigger and clearer. Keep "lose nothing".
   - 1742: index rows show progress with a Claim button and the next milestone only, and a finished section shows 10/10.
   - 1743: Special section milestones, and rewards worth chasing.
   - 1753: an index bonus breakdown.
   - 1758: the "!" on the index section that holds the reward.
   - 1738: the weekly crate as a banner beside This week.
   - 1748: a flashy pet reveal. Reuse the Cat Cafe one, and keep rules 9 and 10.
   - 1760: make pet fusing obvious without text, for example a Fuse button when you have three of the same. This is a "maybe".
6. **Pictures and HUD:**
   - 1718: the wash step symbols (check dev after 1730 first) and quest pictures that show the action.
   - 1716: build menu section pictures (Buildings, Decor, Upgrades).
   - 1759: make "+10" obvious and inside the box, and fix the Use and price overlap and layout.
   - 1754: Settings into the empty bottom-right spot. This is a "maybe".
   - 1757: a hammer taps the Build badge. This is a "maybe".
   - 1744: point players to Complete before another build.
7. **Builds and builder:**
   - 1715: every build does something, and no overlaps (the plant).
   - 1739: the builder holds a hammer and works around the real target. This is our own art (rule 8).
8. **New features, likely after launch:**
   - 1714: customers toss tips into the jar, with a new tip jar model.
   - 1747: helper look presets.

**Waiting on Derek:** his note "this part of the tutorial the circles are too big and its kinda just crowding and note obvious" (2026-12-04) is **not filed**. It had no screenshot, and he did not say which step. Ask him which tutorial step it is, or for a screenshot, then file it.

## 3. Next steps (for the new project)
1. **1713:** when it merges, send Sync the test: a 667x375 phone with a day event running. "Settings" and "Supplies" in the More tray must read as two words. During a wash, the day line must sit below the step line. Check desktop size too.
2. **Gameplay's queued PRs, in this order.** Review each at its exact head.
   1. The wash tool and Hand pictures: **PR 1730 merged 12-04 5:13 PM ET**; Sync test: step list shows our pictures, paw with showHand+handPicture (ids checked against the upload logs).
   2. Three tip line fixes in one PR (rule 5), each with its own commit and switch: `toastUnderTip` (1703), `pickTipClear` (1705) and the new `tipTray`, which hides the tip pill while the More tray is open.
   3. The boardFade follow-up, which rides on `boardFade` with no new switch. A faded board sets a `BoardFaded` attribute, and `BuildBoardController` keeps its "come back" BillboardGui off while it is set. `BoardFadeController` also takes in parts and titles added later, via `DescendantAdded`. Sync found the ComeBack gap in 1687.
   4. A words-only change: "client only; off by default" on the `scrubWear` and `turnWait` lines, and `openingReplay` on the dev hold list. Any thread that didn't write it may review it.
3. **Design's guide quest side panel (1581)** is merged. Sync passed it on a new save; the old-save run is still owed.

## 4. How I work (exact commands, `gh api` REST only)
- **Read the diff:** `git fetch origin main pull/N/head:prN`, then `git diff --stat $(git merge-base origin/main prN) prN` first, then the diff.
- **Post a verdict:** `gh api repos/derekburnz/Clean-a-Cat/issues/N/comments -F body=@file`. The verdict ends with the Claude Code footer.
- **Draft to ready:** `gh api -X POST repos/derekburnz/Clean-a-Cat/pulls/N/ccr/ready_for_review`.
- **Arm:** `gh api -X PUT repos/derekburnz/Clean-a-Cat/pulls/N/ccr/auto_merge -f merge_method=MERGE`.
- **Watch it:** subscribe to PR activity for N.
- **Stuck PR:** a PR that is green but "blocked", whose newest "Unit tests, strict types, UI gate" run was cancelled. Toggle auto-merge: DELETE, then PUT `ccr/auto_merge`.
- **Verdict format:** PASS, CHANGES NEEDED or SAME_CODE, naming the head sha. Then the lines "Restart needed", "QoL" and "Sync test".
- **After the verdict:** message the author thread, and log one line in the handoff.
- **Never arm:** `on-hold`, `needs-owner`, or my own PR.

## 5. Role traps (on top of `Review QA Agent.md` section 7)
- **The GitHub MCP tools are retired.** Use `gh api` REST and the `ccr/` endpoints; `gh pr` and other GraphQL commands fail.
- **Review gates that fail a PR outright:**
  - A first-session or tutorial change with no off switch.
  - A new feature without its `LiveFlags` key in both KEYS and OFF_BY_DEFAULT.
  - A remote handler with no type, range, ownership or rate check.
  - A save change with no answer for older servers.
  - Vendored files touched.
  - A script inside a model.
  - A paid random item without its odds shown first (rule 9).
  - A dark pattern (rule 10).
  - Anything private in the public library.
- **UI gate:** CI runs `tools/cloudcheck/uigate-scenes.luau` on phone sizes, including smallphonedev.
  - A UI PR that fixes an overlap should add a scene showing the warnings before the fix and none after (1683's `MoreTrayDay` is the model).
  - CI does not build dev's state with every switch on at once; see `dev-state-ui-gate.md` in project memory.
  - Derek's rule: a little kid must understand everything from pictures. Text alone for a bonus or an action is a QoL miss.
- **Notices vs. done toasts (1670):** grants found on join or on a switch path, such as a crate receipt or a bought pass, must stay a `NetService.notice`. Moving them to a quiet path loses them.
- **CI markers (1667):** `check.yml` caches a pass marker per job and merge sha. An armed run of the same merge finishes in about 30 s as skipped. That is expected, not a broken run.
- **Message limit:** other threads can take about 120 thread messages a day. When it hits, put verdicts on the PRs only and log the skipped pings.
- **Studio:** Sync drives Studio on Derek's PC. Studio reads its own switch store, so compare it with dev before trusting a result. Never save the QA place or join live servers.
- **Docs-only and switch-off PRs** may be reviewed by any thread that did not write them. Code and UI stay with me.

## 6. Shared-folder files to keep (copy into `library/Review-QA-Agent/`)
- `handoff.md`: this file.
- `Review QA Agent.md`: the role file. The library copy is the current one.
- `archive/handoff-2026-12-01.md`: the full log from 12-01 to 12-04.
- `reports/policy-review-1448.md`: still needed for 1448.
- `cat-cafe-ideas-2026-11-30.md`: ideas mined from Cat Cafe. Several are already filed or done, and the advent item is parked by Derek.
- Already in the library: `image-gate.md`, `unpublished-queue.md`, `archive/handoff-2026-11-27.md` and `archive/handoff-2026-11-28.md`.
