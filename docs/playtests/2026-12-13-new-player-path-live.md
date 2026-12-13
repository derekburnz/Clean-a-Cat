# New player path with live switch state, 2026-12-13 (issue 3046)

A QA pass of the first session and first week as live has them: version 94 from commit 3a40936, with the live switches as the newest `flags.yml` compare run shows them (dev and live the same but for `crateShop`, `crateBuyTidy` and the test switches `starterAlways`, `ownerTest` and `figureWatch`; `ceilingLooks`, `frontLooks` and `lineVariety` reached main after the live build). Code read at main 83d1c99. Not a Studio playtest and not a look at the live game: each point was traced in code, in the UI gate or in a workflow log.

The two passes before this one read the rules line by line (`2026-12-12-gameplay-qa.md`, `2026-12-13-merged-fixes-review.md`). This one looked for what they could not see: things that are right in code and on dev but differ on live, because live has its own ids, strings, keys and grants.

## Verdict
The new player path holds up in code with live's switches. Three live-only gaps were found. One is fixed already by a tools thread, one has a fix merged behind a switch, one waits for pictures. Nothing found blocks play or takes anything from a player.

## Found
| Issue | Area | Finding | State |
|---|---|---|---|
| 3051 | tools | Live last got Use permission on its pictures on Dec 10. The live build used 25 picture ids added since (tool level pictures, wallpaper tiles, pet accessory pictures, the camera sky buttons), granted on dev only, so they very likely drew as emoji on live. Nothing granted live after a publish | Granted on live Dec 13 16:18 UTC by a tools thread; PR 3053 makes every live publish grant |
| 3052 | gameplay | Live offers a notification it cannot send. The live experience has no build_done, hotel_ready or away_coins message id and no notification key, yet `longBuildOffer`, `pillBell` and `notifyAsk3` are on there. A player taps the bell on a long build, says yes to Roblox, and no message comes. The go-live checklist says these wait on the live string | Fix merged (PR 3054): switch `bellReal` hides the bell where the server cannot send. It turns on in dev by itself; on live the bell stays until Derek says the switch may go on there. Making the live string and key needs his word too |
| 3050 | store-art | Twelve icon names have no uploaded picture and draw as an emoji: Finish now, Clock, Bolt, Hotel, the Thank You heart (a Robux card), snow globe shard, the build bell, Drop, the feedback mailbox pin, Pencil, Skip, Shuffle | Filed |

## For Derek to decide (each with a pick)
- **Notifications on live.** Pick: yes, install the key and make the build_done and hotel_ready strings on live (a tools thread runs `notify-key.yml`; it needs his words). Until then, pick: turn `bellReal` on for live so the bell is hidden there (it needs his words; the off switch stays for rollback).
- **Suds's notification ask** says "A ding for new events and your daily spa news". No event message exists, and the daily one is not sent on dev or live (no away_coins string, and it needs `strays`, which is held). Pick: keep the ask (it gathers opt-ins for later) but change the line to what is true today, for example "A ding when your build is done", once the live string exists.
- **The Codes stand opens the Shop** on its Featured tab when a player walks onto its ring (`codesWalkUp`, "so the store is seen first"). It is Derek's own exception to "no menu opens by itself", written down. Noted only because the first thing a child sees after walking up for a free code is Robux cards. Pick: open it on the Codes tab instead.
- **Struck prices on the launch sale.** Each struck price is the price the item returns to, and the card shows what Roblox really charges, so it is honest as built. No item has yet sold at its struck price. Pick: keep, and end the sale on a set day so the struck prices become real.

## Checked and sound
- **Live ids.** Every product and pass sold on live has its live id; a product with id 0 (the two accessory packs, the snow globe Robux rolls) is hidden and the server refuses its prompt (`Products.id`, `PurchaseService.prompt`, `StoreTabRules.packEntries`). Five of ten live badges have ids; a badge with id 0 is never awarded and never marked, so it is given on the first check after its id lands.
- **Dev-only branches.** Every `DEV_GAME_ID` and `IsStudio` branch read: the back door costs 1,500 coins on live and 50 on dev (no goal or guide step depends on the price); the event clock shift, owner test buys, Reset my game and the always-on Starter Pack are refused on live by the game id.
- **Crate shop off on live.** Only the crate window's Robux rows read `crateShop`; nothing else points a player at a buy that is not there.
- **No menu opens by itself.** Every `UI.open` call in the controllers was read. All follow a tap or a prompt, but the walk-up stands (Derek's exception, never in the tutorial or a session's first seconds) and windows that come back after a look at a crate's chances. The check in card never opens by itself with `checkinTap` on. In the first session `popupHold` and `firstCalm` hold asks and the event lines back.
- **Odds.** Crates sit on the free CatPass track only; the paid track gives looks, coins and Finish nows, nothing random. Coins buy nothing random. The snow globe page's shares add up (six Rare items at 12.5% make its 75%). The older policy review (1448) says no product gives coins; the CatPass paid track does now, which is still fine because coins buy nothing random.
- **Switch needs.** Every switch whose needs name another switch was checked against the held list: only `comeBackNotify` needs a held one (`strays`), and it then sends nothing.
- **Redeem codes** are set on live as on dev (codes workflow runs of Dec 10).
- **UI gate with live's switches.** Run at 844 x 390 and 667 x 375 with dev's state less the five switches live does not have and the three added to main after the live build: passed, 674 scenes each, no new finding.

## Gate gap found
`tools/opencloud/dev-switch-hold.txt` still lists `christmasEvent` as held, though it is on in dev and live. So the gate's dev state runs every scene without the Winter Bells pill, and the scenes' own close step hides it too: what every player sees on the HUD this month is checked only in its own few scenes. A run with the pill left on in every scene is described below.

Result of that run (2026-12-13, local, hold line removed and the scenes' close step changed to leave the pill, `christmasEvent` and `ChristmasOn` on; live switch state; phonedev and smallphonedev): **passed**, 674 scenes each. It is only a partial check. The pictures show the pill in some HUD scenes (`HudBuildTrackTwo`, `BellPill`) and not in others (`HUD`, `HudAllButtons`, `HudAwayLine`), so those scenes reset it some other way. Issue 3058 (tools) asks for the stale hold line to go and for the gate to draw the pill in the plain HUD scenes.

## Not checkable from a cloud thread
The live game itself: pictures loading, the five live badges, a live server's log line for the missing message id. A short list for Derek on live, in a new server: the Upgrade board's level 2 and 3 tool pictures show (no emoji); a long build's pill shows no bell once `bellReal` is on.
