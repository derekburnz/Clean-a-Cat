# Go-live batch: every switch merged on 2026-12-08

One list for Derek's single OK (issue 2270). Nothing here has run on live. Every live run below needs `owner_go_ahead` set to Derek's own words; a restart needs his words too and is never part of this page.

Read with `docs/growth/go-live-checklist.md` section 3 (order, guards, the closed list) and the one-line files in `docs/growth/go-live/`.

**Out of date since 2026-12-28:** every line here that waits for old servers to be gone. No push or switch waits for that any more (`library/_shared/rules.md` section 5).

## How to read it

- **Running** means the code reads the switch each time it is used or listens for its change, so a flip reaches every server running this build in about a minute. **New servers** means the code reads it once, when the server starts. Decided from the code, not guessed (file and line in the tables' notes).
- **Save field** means the switch writes a new save field. `SaveSchema.migrate` keeps keys an older server does not know, so nothing is lost, but the checklist's rule stays: such a switch goes on only once every live server runs the build, so no player moves between a server that has the feature and one that does not.
- **First session** means a new player sees it in their first minutes: Derek's own run on dev first (rule 16).
- **Dev** is the dev state read with `flags.yml` dev `show` at 2026-12-08 20:49 UTC (run 48158154115).
- **Needs** comes from each switch's comment in `LiveFlags.luau` and its go-live line; "nothing" means neither names another switch.
- **Clean day** means 24 hours on dev with no new console error or bug ticket. Every switch below merged today, so none has a clean day yet; each group gives the earliest time it can have one (merge time plus 24 hours, UTC, and Eastern in brackets).

## Before any group: the build itself

Every switch below needs live servers running a build that holds its code. Live has none of it until issue 2252 (publish current main to live) runs `publish.yml` with the sha Derek tested. A publish reaches new servers only: a live server started before it never sees any of these switches, whatever the store says. So after the publish, flip a group only once the old servers are gone (they close as players leave) or Derek has said to restart. Only one switch below, `townRing`, needs new servers on top of that.

## The order

Run `show` on live first and skip what is already on. Then one group at a time, one `flags.yml` run per group, then `show` again to confirm, then the Review-QA smoke on live (join, one wash, rejoin, console clean), then the next group. Log each group's UTC minute in `docs/devlog.md`. The off switch of each stays for rollback (`value: false`).

The `flags.yml` inputs are the same for every run: `target` live, `action` set, `value` true, `key` the group's list exactly as written, `owner_go_ahead` Derek's words. From a thread:

```
gh api -X POST repos/derekburnz/Clean-a-Cat/actions/workflows/flags.yml/dispatches -f ref=main \
  -f 'inputs[target]=live' -f 'inputs[action]=set' -f 'inputs[value]=true' \
  -f 'inputs[key]=<the group list>' -f 'inputs[owner_go_ahead]=<Derek'"'"'s words>'
```

### Group 1: funnels (quiet, analytics only)
Clean day from 2026-12-09 17:24 UTC (12:24 PM ET). Growth-Agent writes the stop lines first. All server, all running; the per-join funnels (`onboardingV2`, `returnFunnel`, `returnFunnelV2`, `starterFunnel`) count players who join after the flip.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `onboardingV2` | nothing | no (watches it) | on | running | FunnelService, Telemetry read per step |
| `playtimeV2` | nothing | no | on | running | Telemetry per mark |
| `washFunnel` | nothing | no | on | running | FunnelService per step |
| `shopFunnel` | nothing | no | on | running | |
| `starterFunnel` | nothing | no | on | running | |
| `returnFunnel` | nothing | no | on | running | new saves only |
| `washFunnelV2` | nothing | no | on | running | |
| `returnFunnelV2` | nothing | no | on | running | new saves only |

Run: `key` = `onboardingV2,playtimeV2,washFunnel,shopFunnel,starterFunnel,returnFunnel,washFunnelV2,returnFunnelV2`. Smoke: join a fresh test save, one wash; Growth-Agent sees `onboarding_v2` and `wash_v2` steps the next day.

### Group 2: the first minutes and the wash
Clean day from 2026-12-09 20:24 UTC (3:24 PM ET). Every one is first session: Derek's own fresh save run on dev, phone size too, before this group. Wash switches take effect from the next wash a player starts, never mid wash.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `popupHold` | `askQueue` | yes | on | running | client, read per pop-up (AskController, UI) |
| `foamSplit` | nothing (looks best with `latherFoam`, `washMeter`) | yes | on | running | server per wash (SpaService), client per wash; read the dev coin rate a day after |
| `foamCoat` | nothing (fills the Foam up step of `foamSplit`) | yes | on | running | client per wash |
| `washTool` | nothing | yes | on | running | client, listens for the change (ToolOnCat) |
| `hintOnCat` | nothing | yes | on | running | client per hint (ShowHow) |
| `tubFill` | nothing | yes | on | running | client per wash camera; Derek's look at Peaches, Biscuit and a dark cat |
| `goalPath` | `guideQuest` | yes | on | running | server listens (GuideService) |
| `gettingStarted` | `guideQuest`, `guideGo`; `checkinCard` for the day row | yes | on | running | client listens (QuestTracker) |
| `stuckPointer` | `guideQuest` | yes | on | running | client, read each check |
| `returnGift` | `pets` | yes (day 2) | on | running, save field | read when a save loads, so players who join after the flip; note its minute beside any D1 read |
| `treatsBoard` | `checkinCard` | yes | on | running | client polls |

Run: `key` = `popupHold,foamSplit,foamCoat,washTool,hintOnCat,tubFill,goalPath,gettingStarted,stuckPointer,returnGift,treatsBoard`. Smoke: fresh save, first wash start to recap (scrub, foam up, rinse order; tool at the pointer; hint on the cat), a pop-up never over the wash, rejoin.

### Group 3: HUD, menus and windows
Clean day from 2026-12-09 20:38 UTC (3:38 PM ET). All client view code, nothing saved except `helperLooks`; each reads the switch when its window or button draws, or listens for the change. `hudQuick` changes the HUD every new player sees, so it rides on Derek's dev run (phone and computer) and goes first.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `hudQuick` | `gameHud`; Claim needs `playGifts` (group 4) | yes | on | running | SideButtons and WindowTabs listen |
| `questPassAwards` | `questTabs`, `quests`; Awards shows with `achievements` | no | on | running | AchievementController listens |
| `indexTabs` | `catIndexWindow` | no | on | running | read when the Index opens |
| `profile` | nothing | no | on | running, save field | server per request (ProfileService) |
| `cosmeticsMenu` | `passWear`, `catPass` | no | on | running | |
| `helperTabs` | `helpersWindow`, `workers`, `tubLook`, `buildCatalogue`, `buildLines` | yes (after Jo) | on | running | HelpersWindow listens; with or after `tubLook` |
| `helperLooks` | `workers` | no | on | running, save field | WorkerService listens; check its 10 pictures load on live first (rule 18) |
| `toolLocks` | `buildWindow`, `bowTiers` | no | on | running | read when the Build window draws |
| `buildPieces` | `spaTiers`, `buildLines` | no | on | running | |
| `crateLuck` | `crateTypes`, `crateWindow` | no | on | running | CrateWindow listens |
| `streetArch` | nothing | no | on | running | client checks every few seconds (StreetDressController); street only, nothing on the ring |
| `closedSpa` | nothing | no | on | running | same |

Run: `key` = `hudQuick,questPassAwards,indexTabs,profile,cosmeticsMenu,helperTabs,helperLooks,toolLocks,buildPieces,crateLuck,streetArch,closedSpa`. Smoke: open each window once on a phone size and a computer, wear a helper look, rejoin.

### Group 3b: friends (before the game opens to players and before the money group)
Decided in PR 2296 (issue 2293). Four switches in this order, each only on Derek's word, all before the first players are let in. Settings first, no code, on promotion day (Derek): server size six and the private server price, 25 Robux a month, set once, because changing the price later cancels every active private server. Joining a friend needs no switch.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `visiting` | nothing | no (one Settings row) | on | running | VisitService listens; same run as `friendBonus` |
| `friendBonus` | nothing | no | on | running | VisitService listens; +10% a friend in the server, at most +30% |
| `inviteChip` | `friendBonus` | yes (shows only once the first session has settled; Derek's own run on dev first) | on | running | InviteController listens; the same day, right after `friendBonus` |
| `friendWash` | `visiting`, `customers` | no | on | running, save field | FriendWashService listens; last, and only when no old server runs |

Runs: first `key` = `visiting,friendBonus`; then, the same day, `key` = `inviteChip` (turn `onboardingFunnel` on before it, so `invite_shown` and `invite_opened` have a baseline); then `key` = `friendWash`. `friendWash` is the only one that saves a new field, so it goes on before the first players are let in (no servers, so no restart) or after a restart Derek OKs. Smoke with two accounts that are Roblox friends: join the friend from the friends list; the friend turns visiting off in Settings and the visitor is moved to the pavement; both see the friend chip and the bonus line on the recap; on a new save the Invite chip is not there during the tutorial and later a tap opens Roblox's invite window; at the friend's tub hold Help wash until the paw fills and both get the coins; a player who is not a friend gets no prompt.

### Group 4: progress and rewards (save fields)
Clean day from 2026-12-09 20:25 UTC (3:25 PM ET). Every one but `rareShout` and `collectionBonus` writes a save field, so only once every live server runs the build.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `achievements` | nothing (tracks show with `pets`, `dirtLevels`, `bowTiers`) | no (from 1 hour) | on | running, save field | AchievementService listens |
| `achievementTitles` | `achievements` | no | on | running | |
| `playGifts` | nothing | yes (2 min dot) | on | running, save field | PlayGiftService listens; on before or with `hudQuick`'s Claim |
| `spaHearts` | `spaPlot` | no | on | running, save field | SpaHeartService listens |
| `rareShout` | nothing (`toastCards`, `settingsCard` for looks) | no | on | running | read per shout |
| `collectionBonus` | `petPerks` caps | no | on | running | read per perk count (PetService, PassWearService) |

Run: `key` = `playGifts,achievements,achievementTitles,spaHearts,rareShout,collectionBonus`. Smoke: wait 2 minutes for the first play gift and claim it, like another spa's heart sign from a second test account, rejoin and see both kept.

### Group 5: money
Clean day from 2026-12-09 20:25 UTC (3:25 PM ET).

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `coinSideBySide` | `passes`, `coinLadder` (live pass ids) | no | on | running | read when the Shop draws; the server still refuses 3x without 2x |

Run: `key` = `coinSideBySide`, after the checklist's money group (passes made, ids in `Passes.luau`). Smoke: Shop shows 2x and a locked 3x; a tap on 3x points at 2x, no prompt.

### Group 6: the town (held: see below)
`townRing` is the one switch that **needs new servers**: PlotService places the street or the ring once, when the server first reads its switches (`PlotService.luau` refresh, placed once), and sets the `TownRing` attribute everything else on the square reads. A running server keeps the street for life. The rest of the town flips in a running server (TownMapService, LeaderboardService, TownStallService, GiftService and FeedbackStandService listen), but shows only on a server placed with the ring.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `townRing` | the town model on live | yes (where the spa stands) | **off (held)** | **new servers** | |
| `townMap` | `townRing` | no | on | running | |
| `townBoards` | `townRing` | no | on | running | turn on early: Washers counts from the day it is on |
| `townStall` | `townRing`, `pets`, `spaSupplies`, `buildCatalogue` | no | on | running, save field | |
| `townGift` | `townRing`, `giftStand`, `pets`, `groupVerify` | no | **off** | running | Derek 2026-12-08: remove the town gift stand; off on dev and live (issues 2318, 2321) |
| `feedbackMailbox` | `feedback`, `townRing` | no | on | running | must never be on where the ring is not placed: it hides the spa stand and Settings' Send feedback. Set false on dev 2026-12-08 20:54 UTC while the ring was off there; turn it back on in dev now that `townRing` is on there |
| `codeStall` | `codes`, `storeTabs` | no | on | running | on the street too (StreetDressController) |
| `townSky` | `townRing` | no | on | running | client listens |

Run, once the holds below are lifted and Derek has said restart (or no street server is left): first `key` = `townRing`; then, after a smoke on a new server, `key` = `townMap,townBoards,townStall,feedbackMailbox,codeStall,townSky` (never `townGift`: Derek removed the town gift stand). Smoke: on a new server the spas stand round the fountain, Map travels to each pin and home, the boards fill, the stall sells and the mailbox opens.

### Group 7: Winter Bells (held: see below)
Event start is `ChristmasRules.START` on main: Sat 2026-12-12 15:00 UTC (10 AM ET; PR 2268, issue 2261). Live v86 (commit 7fd0dc1) had the old start, Thu 2026-12-10 00:00 UTC; live v88 (commit c962f3f, published 2026-12-09 00:08 UTC) has the Saturday start, so they went on in live on 2026-12-09 at 10:25 UTC, with `hudSize`, on Derek's standing OK that live matches dev. These go on before the start; the event clock keeps the event closed until then, so turning them on early shows nothing.

| Key | Needs | First session | Dev | Flips | Notes |
|---|---|---|---|---|---|
| `christmasEvent` | its HUD and booth passed (issue 2051), Jingle a pet `givePet` takes | no | **off (held)** | running, save fields | BellService reads it per call |
| `eventBooth` | `townRing` | no | on | running | the booth model on the square |
| `winterFx` | `christmasEvent` | no | on | running | client listens |
| `passChristmas` | `christmasEvent`, `catPass` | no | on | running | its `bellsSource` reads as bells on an old server, so no restart needed |
| `eventGacha` | `christmasEvent` | no | on | running, save field | odds page shows first; `bellsGacha` |
| `advent` | `christmasEvent` | no | **off (set false)** | running, save field | its go-live line asks for a restart Derek OKs (no old servers); the later, the more doors are grey |
| `adventStar` | `passWear`, `catPass`, `advent` | no | on | running | PassWearService listens |

Run, once held reasons are cleared: `key` = `christmasEvent,eventBooth,winterFx,passChristmas,eventGacha,advent,adventStar`, before the start time above. Smoke: the bell pill shows, the booth window opens, the odds page shows before the first roll, today's advent door opens once.

## What ran on 2026-12-08

Derek asked that live hold what dev has (2026-12-08 4:41 PM ET). Live build v86 (commit 7fd0dc1) was published at 20:56 UTC. At 21:45 to 21:58 UTC, 346 switches were set on in live (every one on in dev and off on live, not only this page's), and `openingReplay` and `starterNoClock` were set off to match dev. After that, live showed 522 on and 44 off. These 21 were still on in dev and off on live, on purpose:

- Winter Bells (`christmasEvent`, `advent`, `adventStar`, `passChristmas`, `eventGacha`, `winterFx`, `townWinter`, `eventBooth`): v86 had the old start date (above); v88 fixes that.
- Robux with no live product (every live id is 0): `crateShop`, `crateBuyTidy`, `starterPack`, `catPassPaid`, `passPaidEarly`, `finishPill`, `busyBuy`, `builderAd`.
- Dev or owner only: `ownerTest`, `starterAlways`, `figureWatch`.
- `badges` (every id 0) and `hudSize` (merged after v86; live v88 has it, so it can go on now).

`townGift` is off on both. Servers started before the publish have none of this code, and servers started before 21:58 UTC keep the street (`townRing` is placed at start); live v88 was published at 2026-12-09 00:08 UTC, so servers started since then have all of it.

## Held back, and why

- **Every group until its clean day** (times above). The batch can go as one OK on 2026-12-09 after 20:38 UTC (3:38 PM ET) for groups 1 to 5, if Review-QA has logged no new dev error for them by then.
- **`townRing` and group 6:** off in dev (`dev-switch-hold.txt`): waits for the town look in Studio and the dev hold to lift (issue 2128) and the snow dress and red mailbox (issue 2232). The other town switches are on in dev but have never shown there, because the ring was never placed; they need their own clean day with the ring on. `townGift` stays off: Derek removed the town gift stand (2026-12-08). And `townRing` needs new servers, which is Derek's call.
- **Group 7:** `christmasEvent` is held in dev and `advent` is set false there, so none of the Christmas switches has run on dev. They wait for the Christmas dry run with the event clock (issue 2269) and the snow globe picture (issue 2242), then go on before the start time.
- **`eventGachaRobux`:** off in dev (hold file) and not in any group. It needs the three Robux products `GachaOne`, `GachaFive`, `GachaTen` made by Derek with his prices and their ids in `Products.luau` (all 0 today, issue 2194; no issue yet asks Derek to make them), Review-QA's pass of the PolicyService gate, and Derek's own yes. Related: issue 2243 (Pass rolls as free tokens), issue 2242 (snow globe picture).
- **`badges`:** on in dev but every badge id in `Badges.luau` is 0 for dev and live, so it awards nothing anywhere. Waits for issue 2146 (fill the dev ids) and the live ids, then a check that First Wash is given once.
- **Never on live:** `exampleFeature` (a template).

## Switches counted

56 switches merged on 2026-12-08: the 53 added to the closed lists in `LiveFlags.luau` that day plus `adventStar`, `helperTabs` and `passChristmas` in `LiveFlagSwitches/`. All 56 appear above: groups 1 to 5 (39), the town (8), Winter Bells (7, `eventBooth` with them), and `eventGachaRobux` and `badges` held on their own (2). `exampleFeature` moved to its own file the same day and stays off. Group 3b (the four friend switches: `visiting`, `friendBonus`, `inviteChip`, `friendWash`) is not part of this count: they merged before 2026-12-08 and are listed there for their go-live order (issue 2293).
