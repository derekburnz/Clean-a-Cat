# Deep check of the Dec 12 merges, 2026-12-13 (issue 2992)

Independent read of everything merged on the evening of 2026-12-12, before the live push with its switches on. Main at 49f9080. PRs read line by line against their parents: 2950, 2953, 2972, 2973, 2974, 2976, 2977, 2978, 2981, 2983, 2986, 2989. Not a Studio playtest: every point was traced in code, and the rules were run in the cloud test runner with a scratch spec of edge cases (not kept).

## Verdict
**Safe for live from the code side.** No blocker and no should-fix bug found in the twelve merges. One wording nit on the snow globe odds page is filed (issue 2999, not from these merges). The usual gates still stand: Derek's dev test, `check.yml` by hand on the sha he tested, then `publish.yml` live with his words.

## What was checked
| Area | Checked | Result |
|---|---|---|
| `createdStamp` (2972) | `SaveSchema.migrate` always leaves `createdAt` a finite number, so the `<= 0` read cannot throw in `load`; the vendored ProfileStore gives `FirstSessionTime` from `MetaData.ProfileCreateTime`; every reader (`ReturnGiftRules.due`, `TelemetryRules.isDay2` and `dayOffset`, `SplitRules.inHoldout`, `SaveSchema.stampStarter`) | Clean. The holdout starts to mean something, but `HOLDOUT_SWITCHES` is empty and `splitTests` is held off, so nothing changes for players. An old save that never got the return gift gets it on its next later-day join, as designed |
| `saveSeenStamp` (2972) | `OnSave` fires before every write; `release` stamps in `finalize` and clears the session first, so the reset replacement is never stamped; all time-away readers use `lastSeenAtLoad` | Clean |
| `keepPaidItems` (2974) | `LooksPackRules.add`, `SupplyRules.clean`, `ChristmasRules.keepOwned` and `keepSources` with strangers, duplicates, empty text, numbers, NaN and huge counts; every writer of `packs`, `supplies`, `bellsItems`, `bellsSource`; the x10 roll path (`giveAll` reads the save's list, not the rolled copy) | Clean. Strangers are capped at 40, kept once and never read |
| `presentsAtEnd` (2973) | `presentsBells` with missing, NaN, negative and huge day fields; paid once behind `bellsEnded`; presents counted as given; skipped while the dev clock shift is set (2977) | Clean. 21 days played and nothing owned pays 1,100 bells (300 + 400 + 400), the same items `presentChoices` offers |
| `adventTwoDays` (2973) | Door states for Dec 13 with and without it; door 24 at the event end; `canOpen` with NaN, a fraction and text; extra remote arguments refused; the door is saved before it pays | Clean. With it on, door 12 opens again until Dec 14 00:00 UTC |
| Reset keeps paid records (2977) | `ResetRules.keep` then `SaveSchema.migrate` on the fresh save; `keep` runs under `pcall` at release; owner or dev only | Clean |
| `jingleEpic`, `gachaAllOwned` (2976, 2972) | Shown odds sum to 100 either way and the roll reads the same list (200,000 rolls match per normal roll); the odds page is rebuilt each time it opens; the Robux prompt is refused when every item is owned; results read `rarityOf` | Clean. Nit: issue 2999 |
| `doorFlagsKept`, `pickOneEarly` (2972) | Take, Drop and pick orders with both on and each alone: a kept customer is never stamped again, a pushed back front loses only what a pick gave | Clean |
| `boostWholeWash`, `tipFloor` (2978) | Rounding, a nil recap, a zero boost; tips are never 0 (`CatRules` 2 to 20), so the floor never pays from nothing | Clean, matches `late-upgrade-pay.md` |
| Super Brush sale gate (2978) | `ToolService` takes only `ToolRules.offered`, which now needs `washPace`; an owner keeps the tool and its level | Clean |
| `hotelPayBooked` (2972) | Only stays that keep `minutes` (booked under `hotelBig`, or a pet) take the minute pay; an old hour stay pays as before | Clean |
| `spongePassSoap` (2972) | The server only sets the brush strokes; scrub, lather and turns were already the client's call for Bubble Soap, so the pass cannot fall out of step with the server | Clean |
| Server safety fixes (2953) | Code and feedback limits by user id, the settle waits (10 s cap), the left-player guards | Clean |
| `eventFunnel` (2989) | Sends nothing with the switch off; `booth_opened` compares the detail to one fixed name; buy keys stay in `save.funnel`, which old servers leave alone; started by `Main.server.luau` like every service, no require loop | Clean |
| Live badge ids (2986), UI nits (2950, 2981) | Diff read | Clean. The five badges loading on live can only be seen after the push |
| Remotes touched | `OpenAdventDoor`, `RollEventGacha`, `RequestBuyGachaRoll`, `BuyGachaShardItem`, `ClaimBellPresent`, `RequestResetSave`, the code and feedback remotes: types, ranges, state and rate limits | Clean |
| Old live servers (275d100) beside the new build | New saves carry a real `createdAt`, new `funnel` keys and nothing else new in shape; switches an old server does not know are ignored | Clean |

## To know for the push
- **Changes with no switch** reach live with the publish itself: the counter no longer sticks at 3 places when `counterSteps` is on without `buildCatalogue`; the booth says "Ends Jan 3"; reset keeps paid records; the tub tip reads 2/3 when `boxTip` is off; the Super Brush is sold only with `washPace`; the 2953 safety fixes; the five live badge ids.
- **`eventFunnel` on live:** `booth_opened` is only real with `leaveTrack` on, which live still holds. Without it that step is filled in by the first buy (written in its go-live line).
- **Deadlines:** `adventTwoDays` before Dec 24 7 PM ET, `presentsAtEnd` before Jan 4 00:00 UTC; `keepPaidItems` stays on for good.
- **Mixed servers for a while:** old servers roll and show Jingle as Legendary, new ones as Epic. Each server agrees with its own odds page.
- **Not checkable from a cloud thread:** the live switch states and the badges loading on live.

## Filed
- Issue 2999 (design, simple): the odds page says "on every roll", but the sure Legendary every 20th roll moves the long-run shares a little (Gingerbread counter 7.7% against 5% shown, the other ten items a little under). Wording only; best settled before Robux rolls go on.
