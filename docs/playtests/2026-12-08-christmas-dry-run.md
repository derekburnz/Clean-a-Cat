# Christmas launch dry run on dev (issue 2269)

Date: 2026-12-08. Thread: review-qa task thread. Build: dev place version 733 (main `a96019b`, PR 2268 merged: start Sat 2026-12-12 15:00 UTC, 10 AM ET).

## What was run, and what was not

- **Dev build and console.** PR 2268's merge published to dev as version 733. The publish run's headless checks in a real Roblox server of that version: every module loads (267 modules), the street count is inside budget (5,112 of 8,000 parts), and the boot check started every service with dev's switches and printed **no errors and no warnings**. That run is at real time (Dec 8), so the event was closed.
- **Dev switches.** Before the run, `flags.yml show` on dev had `christmasEvent`, `townRing` (both on the dev hold list) and `advent` (set false by hand earlier) off; the other seven (`eventBooth`, `adventStar`, `eventGacha`, `passChristmas`, `winterFx`, `townWinter`, `townSky`) were already on. `flags.yml set christmasEvent,advent,townRing true` on dev turned the three on (run 48162345919). Live was not touched. They stay on in dev: the event clock keeps everything closed until the start, so dev players see nothing new before Dec 12 unless a Studio test shifts the clock.
- **The six time points.** The dev clock shift (`EventClockShift`, issue 2226) is a Workspace attribute set on the server; a cloud thread cannot set it on a running dev server (only Studio's server command bar or the place file can). So each point was run against the game's own rules modules at that exact time (`ChristmasRules`, `AdventRules`, `CatPassRules` in the cloudcheck Luau runtime), and every server loop and client listener that turns a start-time effect on was read to find when it fires. What a player sees on screen at each point is left for Derek's Studio pass below; nothing here claims a screen was looked at.

## The six time points

A "returning player" here played every UTC day from the start. A "new player" joins for the first time at that point. Bells, gift and presents show only while the event runs (`BellService.show` clears every bell attribute otherwise).

| Point (UTC) | Event | Advent doors | Presents waiting | CatPass level 6 | What a new / returning player gets |
|---|---|---|---|---|---|
| Dec 12 14:59 | closed (`ChristmasOn` false) | none to open; 1 to 11 grey, 12 to 24 later | 0 | Bow Tie (season 1 as is) | Both: the normal game. No bells, no snow, no booth window content, no Christmas pass items, gacha closed. |
| Dec 12 15:00 | open | door 12 open today; 1 to 11 grey for good | 0 | Santa hat | Both: snow and town dressing, bell count in the coin pill, today's 50 bell gift at the booth, shop and snow globes open, door 12. |
| Dec 13 15:00 (day 2) | open | door 13 today; 12 missed if not opened | 0 | Santa hat | New: day 1 for them, door 13 only (12 is missed). Returning: day 2 played, new gift, new 350 cap. |
| Dec 18 15:00 (day 7) | open | door 18 today | 1 (returning) | Santa hat | Returning: the day 7 present (pick 1 of the 3 cheapest unowned). New: none until their own 7th day played. |
| Jan 3 23:59 (last day) | open | all 24 past (no door today) | 3 for a player who played 21+ days | Santa hat | Both: shop still open, "Ends Jan 4" on the booth only, no countdown. |
| Jan 4 00:00 | ended | all past | 0 (event over) | Bow Tie (season 1 runs to Jan 7) | Returning: on the first join after the end, bells turn into coins at 10 a bell, once, shown as a notice; bells count gone. New: nothing. |

## Start-time effects: do they appear at the same minute?

Everything follows one clock (`ChristmasRules.running(christmasEvent, ChristmasRules.now())`), so nothing can show before 15:00:00. What differs is how soon each part notices:

| Effect | Turned on by | Delay after 15:00:00 |
|---|---|---|
| `ChristmasOn` attribute, bells HUD, gift, shop | BellService loop | up to 30 s |
| Snow (`winterFx`), town winter dressing (`townWinter`), night sky snow (`townSky`), Index chip | `ChristmasOn` change | same moment as above |
| Snow globes (`eventGacha`) | `ChristmasOn` change | same moment as above |
| Advent doors | AdventService loop (30 s) and AdventController's own clock (20 s) | up to 30 s, independent of the bells loop |
| Christmas Pass items (`passChristmas`) | CatPassService loop only | **up to 60 s**, not tied to `ChristmasOn` |

So at worst the pass changes about a minute after the snow, and at the end it changes back up to a minute late. Filed as **issue 2283** (one line: refresh the pass when `ChristmasOn` changes). Everything else lands inside the same 30 second window.

## End: bells to coins once

`BellService.settleEnd` runs on a player's save load, only when the clock is past FINISH and `bellsEnded` is not set; it sets `bellsEnded` before paying, so a second join pays nothing. A player still in a server at 00:00 keeps a bell balance (hidden, unspendable: earning, the shop and the pass all check `running()`) until the next join, as the design says ("shown once on the first join after the end"). The design also mentions a bell flying into the coin count; the code shows only a notice. That is a look gap, not a failure, and needs no fix before launch.

Dev caution: a dev tester who joins with the clock shifted past Jan 4 gets `bellsEnded` set in their dev save for good, so at the real end that save will not convert again. Dev only; live has no shift.

## First session: anything that opens by itself?

No. None of BellService, AdventService, EventGachaService, BellController, AdventController or GachaController opens a window; the only push is the end-of-event coins notice on join, which is the allowed kind (join-time grants are notices).

## Console

Version 733 boot check: 0 errors, 0 warnings (real time, event closed, before the three switches went on). A shifted run with players needs Studio; see below.

## Go-live list corrections (made in this PR)

- `christmasEvent` said the event runs from 2026-12-10 00:00 UTC; it now starts 2026-12-12 15:00 UTC (10 AM ET), per `ChristmasRules.START` since PR 2268.
- `advent` said doors 1 to 9 are grey with a Dec 10 start; with the Dec 12 start doors 1 to 11 are grey and door 12 is the first.

## Studio pass for Derek (the part only a screen can show)

In Studio on the dev place, start a test with a player, then in the **server** command bar paste one line per point, wait about 40 seconds and look:

1. 14:59 Dec 12: `workspace:SetAttribute("EventClockShift", 1797087540 - os.time())`. Nothing Christmas shows.
2. 15:00 Dec 12: `workspace:SetAttribute("EventClockShift", 1797087600 - os.time())`. Snow, town tree, bells in the coin pill, booth gift, door 12, snow globes; the CatPass level 6 Santa hat may come up to a minute later (issue 2283).
3. Day 2: `... 1797174000 - os.time())`. Door 13, a new gift.
4. Day 7: `... 1797606000 - os.time())`. The present shows only for a save with 7 days played: to see it, step the shift one day at a time (add 86400) and rejoin each day.
5. Last day: `... 1799020740 - os.time())`. Shop open, no door today.
6. End: `... 1799020800 - os.time())`, then rejoin. Bells become coins once; rejoin again and nothing more comes.

Then put real time back: `workspace:SetAttribute("EventClockShift", nil)`. Watch the Output for errors at each step.

## Result

- Every start-time effect is gated on the same clock and none can show before 15:00:00 UTC; the pass lags up to a minute (issue 2283), the rest within 30 seconds.
- Bells to coins happens once, on the first join after the end.
- No console errors on the dev build; nothing opens by itself.
- Not covered from the cloud: the screens at each point and a console with a player under the shifted clock. That is the Studio pass above.
