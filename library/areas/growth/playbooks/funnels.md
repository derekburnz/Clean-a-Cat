# Playbook: funnels with analytics events

A funnel is an ordered list of steps a new player should pass. It shows where they stop. Set it up before launch: a game with no funnel can only guess why players leave.

Roblox concept: `AnalyticsService` lets the server log funnel steps and custom events. Creator Hub draws them under Analytics > Funnels and the custom events pages, about a day late.

## The two funnels every game needs

### 1. The onboarding funnel (overall)
Only must-do steps, in order, about ten of them. Optional things do not belong: a step most players may skip shows a false drop.

| # | Step name | When it is logged |
|---|---|---|
| 1 | joined | the player's first join |
| 2 | loaded | the client finished loading and can move |
| 3 | first_move | the first input |
| 4 | first_action | the first use of the core mechanic |
| 5 | first_reward | the first payout from it |
| 6 | actions_3 | the third success |
| 7 | upgrade_ready | the first upgrade can be afforded |
| 8 | upgrade_1 | the first upgrade bought |
| 9 | area_2 | arrived in the second place |
| 10 | upgrade_2 | the second big milestone |

Rename the steps to the game's own words. Keep names short, lower case with underscores.

### 2. The playtime funnel
Time marks for every player who joins: moved, 30 s, 1, 2, 3, 4, 5, 10, 15 and 30 minutes, 1 hour. It answers "how long do they stay" without waiting for retention numbers. The 30 second and 1 to 3 minute marks line up with the Home recommendation signals.

## A detail funnel for the first five minutes
When the overall funnel shows a big drop, add a detail funnel of about twenty steps for that stretch: every prompt shown, every first tap, each arrival. A funnel must be one ordered line, so optional things go in side events instead.

## Side events (custom events)
- **Time to milestone:** one event per milestone with the seconds since load as its value, so averages can be read per step.
- **Misses and stalls:** a failed attempt, a hint shown and whether the player moved on within 10 seconds.
- **Windows opened** in the first minutes. By plan there should be few; each one is a bug or the player's own tap.
- **Skips:** which scenes players skip and after how many seconds.
- **Left at:** on leave, the last step reached, for players who quit in the first session.

## Rules
- **Log on the server.** The client can lie and can leave before sending.
- **Each step once per save,** and decide whether a later step fills in a missed earlier one. Either is fine; know which you chose.
- **Custom fields are few.** Only a small number of custom fields are sent per event and an extra one is dropped without an error. Use them for the cohort or test group and for one detail. The device comes from Roblox's own platform filter.
- **A changed funnel gets a new name** (`onboarding_v2`). Old data stays under the old name and is never compared across the change.
- **One group at a time.** If an A/B test splits players, put the arm in a custom field so both arms log the same funnel.
- **Keep an event budget.** Roblox limits how many analytics events a server sends per minute. Do not log per frame or per small action.
- **Straight to live.** A funnel that only counts players goes on in live as soon as dev shows its first steps, with no ask (Derek, 2026-12-25; how: `library/_shared/rules.md` section 5).
- **Tell Growth the minute** every switch, publish and restart happens. Reads split on those minutes.
- **Leave broken hours out.** If a build was broken for an hour, drop that hour from both sides of a comparison and say so.

## The launch funnel tabs (issue 2153)
Four more tabs, each behind its own switch (off by default, on in dev by itself). All are sent by `FunnelService` and `Telemetry` (`tabTry` for the tabs that run again, `tabOnce` for the ones logged once per save); steps and names are in `TelemetryRules`. No names or ids go out: a try's session id is a random GUID, and every field is a fixed short word (the device, `first_session` or `later_session`). A step logs only if it is later than the last step of its try, so a late step is dropped, never counted twice. In Creator Hub the tab is under Analytics > Funnels, about a day late; View Events shows raw events sooner, so check the first day there.

| Tab | Switch | Runs | Steps in order | Fields | How to read it |
|---|---|---|---|---|---|
| `wash_v1` | `washFunnel` | once per customer cat (the kitten's wash is `onboarding_v2`) | 1 picked, 2 in_tub, 3 scrubbed, 4 paid | 1 device, 2 first_session or later_session | A drop at in_tub is the carry; at scrubbed is the wash itself; at paid is the photo and recap. Read first_session apart from later_session. |
| `shop_v1` | `shopFunnel` | once per Shop visit (opened to bought) | 1 shop_opened, 2 tab_viewed, 3 item_info, 4 prompt_shown, 5 bought | 1 device | The drop after item_info is price or doubt; after prompt_shown is the Roblox prompt (cancelled). The Starter Pack's own prompt is not counted here. **prompt_shown reads too high** (issue 4711), see shop_v2 below. |
| `starter_v1` | `starterFunnel` | once per save | 1 ad_seen, 2 pack_opened, 3 prompt_shown, 4 bought | 1 device | ad_seen to pack_opened is the button, pack_opened to prompt_shown the window and its price. Only saves that saw the button after the switch went on are in it. |
| `group_v1` | `groupAsk` | once per save | 1 shown, 2 tapped, 3 joined | none | shown to tapped is the tile, tapped to joined Roblox's own prompt. 3 comes only when the server itself saw the player in the group. `health.yml` says in words whether real joins arrive. |
| `return_v1` | `returnFunnel` | once per brand new save | 1 first_session, 2 day_2, 3 checkin_day_2, 4 day_3, 5 day_7 | 1 device | Day steps are exact UTC days after the first join (days 1, 2 and 6); a day with no visit is not a step. Compare with the Retention page. Only saves created after the switch went on are in it. |

`starter_v1` also has `info_viewed` at step 3 (issue 2155): the pack's window stayed open 3 seconds. It went in before the tab went live, so the name stayed; dev rows from before have prompt_shown at 3.

## wash_v2 and return_v2 (issue 2155)
The same tries as `wash_v1` and `return_v1` with the steps those could not see. v1 stays on next to v2 for a week, then the v1 switches may go off; the old tabs keep their data. The server steps come from where `SpaService` and `BuildService` already check the step (`Telemetry.hook`); the client reports only what is a look on its device (`ReportStep("wash_v2", foamed, rinsed or recap_closed)`), and the server keeps those only after its own scrub (or pay) is in the try. A step logs only if it is later than the try's last one.

| Tab | Switch | Runs | Steps in order | Fields | How to read it |
|---|---|---|---|---|---|
| `wash_v2` | `washFunnelV2` | once per customer cat | 1 picked, 2 in_tub, 3 scrubbed, 4 foamed, 5 rinsed, 6 brushed, 7 bow_tied, 8 photo_taken, 9 paid, 10 recap_closed | 1 device, 2 first_session or later_session | The biggest drop between two steps is the wash step that loses players. foamed and rinsed need `washMeter` and `foamSplit` on (they come from the bars); with either off they are skipped and brushed follows scrubbed. recap_closed needs `recapCard`. Claws and perfume are left out: only some cats have them. |
| `return_v2` | `returnFunnelV2` | once per brand new save | 1 first_session, 2 day_2, 3 checkin_day_2, 4 build_collected, 5 day_3, 6 day_7 | 1 device | build_collected is the first build collected from its pill on a later UTC day than the first join (switch `buildTrack`), so it reads as "came back for the build". Compare build_collected with day_3: a save that collected a build and came back on day 3 is the long build doing its job. Only saves created after the switch went on are in it. |

Creator Hub: Analytics > Funnels, pick the tab by name, about a day late; View Events shows raw steps sooner. Read by device first, then first_session against later_session for wash_v2.

`return_v2`'s day steps, `build_collected` and `checkin_day_2` count the UTC day a session began on, never the clock inside it (issue 4358). In builds up to live 118 a first session played past midnight UTC (7 PM Eastern) logged day_2 without the player ever leaving, so day_2 reads too high there: use Creator Hub > Retention for day 1 on those builds.

## Who comes back the next day: return_who (switch returnWho, issue 5300)
`return_v2` counts every new save since the start of a reading, also those who joined today and have had no night yet, so it reads too low and cannot tell a better day from a worse one. `return_who` can. It is a custom event kept in our own counts (`EventTally_v1`, needs `eventTally`), rules in `ReturnWhoRules`, sent by `ReturnWhoService`.

| Field | Words |
|---|---|
| 1 | `first_day`: a new save's first day, as the player leaves. `taken_back`: they came again the same day and left with other words, so the count before goes away. `next_day`: they came back the next day, once |
| 2 | the first day: `under_3m`, `3_10m` or `over_10m` of play, `gift` or `no_gift` (a daily gift claimed), `helper` or `no_helper` (one hired), such as `3_10m-gift-no_helper`. The return carries the same words |
| 3 | `same_day`, or `after_midnight` when it was sent a day after the one it belongs to |

- The new players of a day are `first_day` less `taken_back`. Days are UTC and a visit counts on the day it began, so playing past midnight (7 PM Eastern) is no return.
- **Read it with `health.yml`, `since` the minute of the change, `days` 8 or more.** Lines "New players who came back the next day" and one for each word. A first day counts only once its next day is over, so the first answer comes two to three days after the change.
- The day of the change is on neither side, unless it came in its first or last three hours. A first day before the change whose next day was after it is left out too. So `days` 3 leaves only a day or two before.
- "Than of the others" says who comes back more, not why: a player who likes the game plays longer and claims the gift too. What a fix did is the "than before" half.
- The days of a push read a little low: a player who comes back to a server without this code is not counted as back. The same for a server that stops before it could save.

## The live funnel set (switch cleanFunnels, issues 2356 and 2304)
Derek, 2026-12-08: "the funnels you uploaded were too dev". Ten funnels ran side by side (v1 and v2 copies of onboarding, playtime, wash and return), which is Roblox's whole daily limit of ten. With `cleanFunnels` on the game sends six, one of each kind, modelled on Catch a Cat Cafe's newest (its `onboarding_v9` and `playtime_v1`): `onboarding_v3`, `playtime_v3`, `wash_v2`, `shop_v1`, `starter_v1`, `return_v2`. The copies (`onboarding_v1`, the built in Onboarding funnel that onboarding_v2 used, `playtime_v1`, `playtime_v2`, `wash_v1`, `return_v1`) stop; their old data stays. Switch order and the live check: `docs/growth/go-live/cleanFunnels.md`.

`onboarding_v3`: one run per brand new save, field 1 the device. Every beat of the first minutes is its own step, then the player path of tuning.md 11c. A step done proves every step before it (they are logged with it, in order), as Cat Cafe's funnel does, so a beat whose switch is off is filled in and never shows as a cliff. Fact steps are read off the save every second; moment steps count only where the save stands, and a client report never passes a server step. The list is frozen by a spec: a change means `onboarding_v4`.

Steps 26 and on count only once the first customer's wash is paid (step 25, issue 4359). In builds up to live 118 the daily gift (free to claim from the first second) or an early pet logged steps 15 to 30 at once with no cat washed, so those steps read too high there: read `goals_v2` for the path and `wash_v3` with first_session for the wash.

| # | Step | Kind | When |
|---|---|---|---|
| 1 | joined | fact | a brand new save loaded |
| 2 | loaded | client | the game loaded, the character can move |
| 3 | truck_arrived | client | the truck scene started |
| 4 | box_landed | client | the box is down, the camera is back ("Open the box") |
| 5 | box_opened | fact | the box tapped open |
| 6 | kitten_out | client | he peeked out and shook off ("Pick him up") |
| 7 | suds_picked_up | client | in the player's arms ("Wash him") |
| 8 | suds_in_tub | fact | set down in the tub (or there by himself after 2 minutes) |
| 9 | suds_first_scrub | client | the first rub |
| 10 | suds_mud_off | server | his mud off |
| 11 | suds_brushed | server | his tangles brushed out |
| 12 | suds_photo | server | his photo taken |
| 13 | suds_named | fact | named: "Open the spa!" shows |
| 14 | spa_opened | client | "Open the spa!" tapped |
| 15 | customer_at_door | server | the first customer at the door with their cat |
| 16 | cat_taken | server | their cat in the player's arms |
| 17 | cat_in_tub | server | set down in the tub |
| 18 | cat_mud_off | server | mud off |
| 19 | cat_foamed | client | Foam up done (needs washMeter, foamSplit) |
| 20 | cat_rinsed | client | rinsed |
| 21 | cat_brushed | server | brushed |
| 22 | cat_bow | server | a bow tied |
| 23 | cat_photo | server | photo taken |
| 24 | first_coins | fact | the wash paid (stars over 0) |
| 25 | first_recap_closed | client | its recap card closed |
| 26 to 47 | helper_hired, play_gift_opened, first_tool_bought, second_tub, checkin_claimed, visitor_cat_washed, crate_opened, pet_with_helper, waiting_chairs, wood_counter, index_reward, jo_level_2, spa_tier_2_started, spa_tier_2, third_tub_started, cat_hotel, sam_hired, pets_fused, spa_tier_3_started, spa_tier_3, fourth_tub_started, garden_started | fact | the path, tuning.md 11c rows 3 to 21 (claws and perfume are left out: only some cats have them; the photo prompt is the moment after the brush) |

### onboarding_v4 (switch onboardingV4, issue 4601), in onboarding_v3's place
Derek, 2026-12-25, on the half that `onboarding_v3` loses between first_recap_closed and helper_hired: "revamp our onboarding so it has more details after the first recap closed". Steps 1 to 25 are the same. first_recap_closed is the recap of the first **customer's** cat, the second wash; the kitten's own card is step 14, spa_opened. Rules in `OnboardingV4Rules`. While the switch is on `onboarding_v3` sends nothing (ten funnels a game), and a save that began it never enters v4.

Steps 26 to 85, bold the goals: 26 first_quest_paid, 27 helpers_opened, 28 hire_tapped, 29 **helper_hired**, 30 cat2_taken, 31 cat2_in_tub, 32 cat2_mud_off, 33 cat2_foamed, 34 cat2_rinsed, 35 cat2_brushed, 36 cat2_bow, 37 cat2_photo, 38 **cat2_paid**, 39 cat2_recap_closed, 40 play_gifts_opened, 41 **play_gift_taken**, 42 supplies_opened, 43 **shampoo_bought**, 44 shampoo_readied, 45 **shampoo_used**, 46 cat3_taken, 47 cat3_in_tub, 48 cat3_mud_off, 49 cat3_rinsed, 50 cat3_brushed, 51 cat3_paid, 52 cat3_recap_closed, 53 build_opened, 54 **bubble_soap_bought**, 55 second_tub_started, 56 **second_tub_built**, 57 checkin_opened, 58 **checkin_claimed**, 59 index_opened, 60 **index_reward**, 61 crate_got, 62 **crate_opened**, 63 pets_opened, 64 **pet_with_helper**, 65 market_opened, 66 **market_done**, 67 waiting_chairs_started, 68 **waiting_chairs_built**, 69 wood_counter_started, 70 **wood_counter_built**, 71 **gift_found**, 72 **jo_level_2**, 73 spa_tier_2_started, 74 **spa_tier_2_built**, 75 **cat_hotel**, 76 third_tub_started, 77 **third_tub_built**, 78 **sam_hired**, 79 **wash_more_cats**, 80 **counter_2_built**, 81 **seats_2_built**, 82 spa_tier_3_started, 83 **spa_tier_3_built**, 84 fourth_tub_started, 85 **fourth_tub_built**. The Garden has no step: it is not offered beside the hotel wing, so nobody gets that quest.

- **A bold step is never filled in.** helper_hired is players who hired. A player who skips it and does later things waits before it, and those steps go out once it is done. `onboarding_v3` filled it in from any later step, so its helper_hired can read a little high: compare the two only up to step 25.
- **A plain step is on the way to the next bold one** and is filled in by it. Lost before helpers_opened: the arrow to Helpers is missed or they left. Lost before hire_tapped: the window does not say what to do. Lost before helper_hired: Hire was tapped and refused (coins).
- **Quests pay themselves in live since 2026-12-25 8:33 PM ET** (`mainQuestPays`, build 123). The step list and its rules did not change: the pay is the same request as the old tap, sent by the device once the goal card is in plain view, so every step still counts once, in order. Only the reading of 26 did: before that minute first_quest_paid is "tapped Claim", after it "stayed about two seconds after the recap with the card in view", so a drop there now is players leaving, or a card that is covered. Compare the two sides with `health.yml`, `since` 2026-12-26T01:33, line "After the first recap, against before".
- **Before cat2_taken nobody has to be lost** (issue 5352). Since `shampooOn` (live 2026-12-29 6:23 PM ET) "Use Bubble Shampoo" is done by the buy, so all ten Main Quests can be done with no second cat. A player who does quests first waits before cat2_taken here, however far they get, and one who leaves on any later quest counts as lost there. Never compare helper_hired to cat2_taken across that minute. After the hire read `goals_v4` and `quest_steps_v1`, and for the washes `wash_v4`.
- **A drop is not always a player who left.** `quit_point` has a third field with this switch on, the customers' cats washed by hand: `washed_1` at first_quest_paid left at once, `washed_4` washed on and never hired.
- A drop inside cat2 or cat3 on phones only, with no Shop or window open, fits a crash in the wash; `wash_v4` has every wash, also the claws and the perfume (left out here, only some cats have them).
- Quests off for a player count as done. A changed list is `onboarding_v5`.

`playtime_v3`: one run per brand new save, field 1 the device: joined, moved, then 30 s, 1, 2, 3, 4, 5, 10, 15 and 30 minutes, 1, 2, 3, 6 and 12 hours of play, every session counted. A player who never moves stays at joined.

**When players leave: `visit_v1`** (switch `visitFunnel`, issue 4532; Derek, 2026-12-25: "make a funnel for time checking when players leave"). One run per visit, new and returning players alike. Rules in `VisitFunnelRules`, sent by `VisitFunnelService`. With it and the group tile's `group_v1` (switch `groupAsk`) the game sends all ten funnels Roblox takes a day: `onboarding_v3` (or `onboarding_v4`, switch `onboardingV4`), `playtime_v3`, `visit_v1`, `wash_v4`, `goals_v2` (or `goals_v3`, or `goals_v4`, switch `questTen`), `shop_v1` (or `shop_v2`, switch `shopFunnelV2`), `starter_v1`, `return_v2`, `event_v1`, `group_v1`. No room for another until one stops: `event_v1` stops while `quest_steps_v1` (switch `questSteps`) is on.
- Steps: joined, stayed_1m to stayed_10m one minute at a time, stayed_15m, stayed_20m, stayed_30m, stayed_1h. The drop before a step is the visits that ended in that stretch: a drop at stayed_4m is players who left between minutes 3 and 4.
- Fields: 1 the device, 2 `first_session` or `later_session`, 3 the ad campaign's word (`adWord`). Read `first_session` alone for the ads: later visits are longer.
- `playtime_v3` adds up all the visits of a new save; `visit_v1` starts at zero each time. Use `visit_v1` for when they leave, `playtime_v3` for how much they play in all.
- A server closing (a publish with a restart, an update by Roblox) ends its visits too and looks like players leaving: leave that hour out. The minutes 10 to 15, 15 to 20, 20 to 30 and 30 to 60 are longer stretches, so a bigger drop there is normal.

Side events with it: `step_time` (value the seconds played to reach each onboarding_v3 step, field the step), `stuck` (no new step for 30 s in the first 5 minutes: value the step number, fields the step and the device), `quit_point` (a first session's last step as the player leaves, same fields; replaces left_at and left_at_v2).

## Reading a funnel
- From the cloud, in words and with no number: `health.yml` with `since` set to the UTC minute of an ad start, a publish or a switch (issue 4472). It lays the funnels side by side, so it also shows what one funnel hides. Seen 2026-12-25: funnels answer the same day, while sessions, joins and custom events (`session_end`, `quit_point`, `stuck`) come about a day late.
- **Custom events can stop with no error.** Seen 2026-12-27: live had none after December 24 UTC, all names at once, while the funnels went on and the code that sends them had not changed (issue 4826). `health.yml` with `since` says the newest day of each ("Newest day of the custom events"). Look at that line before you read "not enough data yet" as "nobody did it".
- **Roblox refuses counts past a limit** (issue 5415): 120 a minute for a server and 20 more for each player, all kinds together. With `countQueue` on they wait in a queue on the server, so a step can reach Roblox minutes after it happened when a server fills with new players. A player's own all go out as they leave. One past the limit, which Roblox may have refused, is `counts_lost` (field 1 which count) in our own store, and `health.yml` with `since` says so in the line "Our own counts of the custom events". `wash_stars`, `supply_used`, `hidden_mark` and `achievement_ready` are no longer sent.
- **Our own counts** (switch `eventTally`, issue 4826) stand in while Roblox shows none. The server also counts `session_end`, `leave_where`, `quit_point`, `quit_when`, `shop_visit`, `shop_tab`, `shop_tap`, `purchase_step` (issue 5154), `offer_shown` (issue 5386), `worker_hired` (issue 5168: field 2 `recap` is a hire from the result card's button), `notify_join`, `come_back` (issue 5299: `sent`, `refused` or `retry` with the kind of message, and `joined` with `as_said` or `differs`; only in our store) and `step_time` (only `joined`) in our DataStore `EventTally_v1`, an entry for each UTC hour, with no name or id.
  - `health.yml` with `since` reads both and takes, for each event and side, the one that holds more. The line "Our own counts of the custom events" says which events came from ours. They are minutes old, not a day.
  - They start when the switch goes on in live, on servers with that build. Nothing before that comes back, so "before" can still say too few players: the days from 2026-12-25 to that push are lost unless Roblox repairs them.
  - Only counts are kept, not values: average minutes, `stuck`, `build_wait` and `gift_step` still need Roblox.
  - `health.yml` with `sales` reads `purchase_step` from both: for each UTC day the one that holds more, and its line "Read from" says which. When Roblox has a sale and a day has no `purchase_step` from either, it says the two cannot be compared: `starter_v1` and `shop_v2` alone miss a buy from outside the Shop.
  - `offer_shown` (switch `momentOffer`): once for each wash recap the coin pass row is on screen, field 1 the pass, field 2 the place (`recap`). Against `purchase_step` with `prompt` and `recap` it tells "never shown" from "shown and nobody tapped"; `health.yml` with `sales` says which in the line "The coin pass row on the wash recap", from our own store only.
  - To count another event: a line in `EventTallyRules.EVENTS` and its name in `TALLIED` in `health.py` (the self test holds the two together).
- **Who leaves first** (issue 4693): the same read has "Who leaves first", from Roblox's own numbers, so it also holds players who left before our first step. It splits the first half minute and the first minute by device, system, age and gender, and says whether a group did that before the change too. Half a minute is the finest Roblox gives: ten seconds cannot be read.
  - `TotalSessionsEndedInBucket` is who is **still there** at each half minute, not who ended there, whatever its name says. Who left is the difference.
  - `SessionDurationSeconds` percentiles did not fit any other number we have (its shortest tenth was minutes long while many left in the first), so do not read leaving from them.
  - "Never got as far as a loaded save" holds Roblox's new players against our first step. "Steps of the opening that lose more on one system" finds a step that is only bad on one kind of phone.
  - **"Who stops before the first box opens"** (issue 5065) splits `onboarding_v4` by its device field. The device comes with the game's own loaded report, so `unknown` is a player who left before the game had loaded, or whose device needed over 15 seconds. The steps alone hide them: as they leave, the server still writes down `loaded` and `truck_arrived`, and `box_landed` once 5 seconds had passed.
  - **Consoles against the rest** (issue 5113): `since` with `system` console. Read "against its own days before" first: a gap can open because the other devices got better and consoles did not, as from December 27. One "more" out of many lines can be chance; trust one that comes back in reads with different starts.
  - Crashes, memory and frame rate are given for the game since about December 27, by system and by version.
- A paid wash against the first quest: `wash_v4` holds more players than the quests do, so set `first_coins` against `wash_first_cats` instead. The old line set `paid` against it and read bad with nothing wrong.
- A goal of `goals_v2` counts when it is paid. With `mainQuestPays` (issue 4575) that is about a second after its card is in view, with no tap; before it, when its Claim was tapped (switch `questTapClaim`), not when it was done. So a drop there is players who left or who never tapped: hold it against the play time marks of `playtime_v3`. `goals_v3` and `goals_v4` count a goal when it is finished, paid or not.
- Read by device. A step that is fine on a computer can lose a third of phone players.
- The biggest single drop is the first fix.
- Give the count behind each percentage.
- A drop between "loaded" and "first move" is load time or a confusing first screen, not the gameplay.
- A drop right after a scene or a pop-up is that scene or pop-up.
- Check the funnel still matches the game after any change to the start. A removed step leaves a hole that looks like a cliff.

## Handing a funnel to the engineer
Write a table: step number, step name, exactly when it fires, whether it is logged today. Add the side events with their fields. Open one issue for Gameplay-Engineer and ask for the funnel name to be new if any step changed.

## Where players leave: wash_v3 and session_end (switch leaveTrack, issue 2634)
Derek, 2026-12-09: "when do players leave the most often and if its during a wash what step of a wash do they leave at". Rules in `LeaveRules`, sent by `LeaveTrackService`. With the switch on, `wash_v3` takes the place of `wash_v2` (still six funnels a day of Roblox's ten), and one `session_end` goes per player per session (custom events: 100 names, 3 fields, 8,000 field combinations; this uses under 3,000). No names or ids: a run is a random GUID, every field a fixed short word.

| What | Kind | Steps or fields | How to read it in Creator Hub |
|---|---|---|---|
| `wash_v3` | funnel, one run per customer cat | 1 picked, 2 in_tub, 3 scrubbed, 4 foamed, 5 rinsed, 6 clipped, 7 brushed, 8 bow_tied, 9 perfumed, 10 photo_taken, 11 paid, 12 recap_closed. Field 1 first_session or later_session, field 2 the cat rarity (common to legendary, special). | Analytics > Funnels > `wash_v3`, about a day late. A step done fills in the skipped ones before it (no claws, no perfume, a bar switched off), so the drop from one step to the next is the players who stopped during that next step: a drop at rinsed means they quit while rinsing. Read field 1 apart (first_session is the one that matters), then field 2: clipped and perfumed only really happen for some cats, so read their drops with the rarity filter on epic and up for perfume. |
| `wash_v4` | the same funnel while `sprayFirst` is on (issue 4360) | As `wash_v3` with 8 perfumed, 9 bow_tied, the order that switch gives the wash. | As `wash_v3`, which stops while it runs. In builds up to live 118 `wash_v3` refused the perfume there: a drop at bow_tied is players who stopped at the perfume or the bow. |
| `session_end` | custom event, once as each player leaves | Value: the session minutes (to a tenth). Field 1 what they were doing: loading (left before the save loaded), opening (the box and kitten, field 2 the kitten's wash step), carrying, washing, window, idle, server_close (a publish or restart, not their choice). Field 2 the wash step (scrub, foam, rinse, clip, brush, bow, perfume, photo; unknown when the device never said) or the window (Shop, CatPass, Crate, Pets, Checkin, CatIndex, Queue, Settings, Starter, EventBooth, Advent, other), else none. Field 3 the session band: first_ or later_ then 0_10s, 10_60s (one word, 0_1m, in builds before issue 4827), 1_3m, 3_5m, 5_10m, 10_20m, 20_40m, 40m_up. | Analytics > Custom events > `session_end`, breakdown by Custom field 1 for "what were they doing", then filter field 1 = washing and break down by field 2 for "which wash step". Breakdown by field 3 answers "when do they leave": the biggest first_ band is the first fix. Average value is the mean session length. View Events shows rows within minutes for a check. Leave server_close out of every read. |

**The first 10 seconds** (issue 4827). Roblox's own numbers come in half minutes, so only `session_end` tells them.
- The first minute is `0_10s` plus `10_60s` plus the old `0_1m`: add all three over days that hold both kinds of build. `leave_where` field 3 changed the same way.
- The clock starts when the server sees the player (after Roblox's ad, with `adHold` on). Who gives up on Roblox's own loading screen, or during that ad, is in no band.
- Who leaves before their save loaded is always `later_0_10s` with field 1 `loading`, also on a first visit: the game cannot know yet that they are new. So `first_0_10s` alone misses the players a slow load drove away. Read both.
- In words: `health.yml` with `since`, line "Left in the first ten seconds": how many, on which device, doing what, and whether more left with the save still loading. Compare with before only once `since` and the days before it are all after the live push that brought it; until then the line says so itself.

Read by platform first (Roblox's own filter), give counts with every share, and leave hours around a publish or restart out. The kitten's wash stays in `onboarding_v3`; a first session that quits in the opening shows there and as `quit_point` too.

## The event funnel: event_v1 (switch eventFunnel, issue 2987)
Answers "do players in the Winter Bells event find it and use it". Rules in `EventFunnelRules`, sent by `EventFunnelService`. One run per save, only while the event runs (the save loads, or the event opens while they play). A step fills in the ones before it. No fields: read by Roblox's platform filter. Seven funnels of Roblox's ten with it.

| # | Step | When |
|---|---|---|
| 1 | event_seen | the save loaded while the event runs |
| 2 | first_bells | the first bells earned |
| 3 | booth_opened | the event booth window opened (the device reports it with `leaveTrack` on) |
| 4 | first_bell_buy | the first thing bought with bells: a booth item, a Snow Crate or a snow globe roll |
| 5 | third_bell_buy | the third |

How to read it: event_seen to first_bells is players who never did a task during the event; first_bells to booth_opened is the booth not found (or not tapped); booth_opened to first_bell_buy is price or the items. Bells by source and sink are on the Economy page, advent doors in the custom event `advent_door`. A player who buys before the booth report arrives fills in booth_opened, so with `leaveTrack` off step 3 equals step 4.

## The goals funnel: goals_v1 (switch goalFunnel, issue 4010)
Derek, 2026-12-22: "make a funnel that follows the goals to see what goal people stop at". Rules in `GoalFunnelRules`, sent by `GoalFunnelService`. One run per save, no fields: read by Roblox's platform filter. Eight funnels of Roblox's ten with it.

Step 1 is the goal card showing its first goal (Suds is named). Each step after it is one goal **done**, in the order of the goal card: 1 first_goal_shown, 2 wash_first_cats, 3 hire_jo, 4 open_play_gift, 5 buy_bubble_soap, 6 build_second_tub, 7 claim_check_in_gift, 8 find_your_gift, 9 wash_special_visitor, 10 open_a_crate, 11 give_jo_a_pet, 12 visit_market, 13 build_waiting_chairs, 14 build_wood_counter, 15 upgrade_brush, 16 wash_muddy_cats, 17 open_more_crates, 18 claim_index_reward, 19 level_up_jo, 20 visit_top_players, 21 reach_spa_level_2, 22 open_cat_hotel, 23 build_third_tub, 24 visit_whats_new, 25 hire_sam, 26 fuse_pets, 27 wash_more_cats, 28 upgrade_counter, 29 upgrade_seats, 30 reach_spa_level_3, 31 build_fourth_tub, 32 start_garden.

How to read it: the drop from one step to the next is the players who stopped on the next step's goal. A drop at open_play_gift means they hired Jo and never opened a play gift. The biggest drop is the goal to fix first. Players still working on a goal look like a drop too, so read a day's new players a few days later, and expect the late builds (from reach_spa_level_2 on) to fill slowly.

What counts: a goal is done when the card moves past it. A goal passed without being asked (its switch off) counts with the next goal done, so it shows no drop of its own. Only saves still on their first goal when the switch goes on start the funnel. What happens before the goal card is `onboarding_v3`. A goal added, removed or moved turns the spec red: give the new list a new name once this one has sent on live.

**goals_v2** (switch `shampooEarly`, issue 4293) takes over while that switch is on: 28 steps, the same reading, in the new order (5 buy_bubble_shampoo, 6 use_bubble_shampoo, then the builds) and without the goals taken off the track. Nine funnels of ten with it. A save that started goals_v1 never enters it, so compare the two by day of first join.

Its steps, checked against the goals players get on 2026-12-25 (issue 4533; `ShampooEarly.spec.luau` goes red when they part): 1 first_goal_shown, 2 wash_first_cats, 3 hire_jo, 4 open_play_gift, 5 buy_bubble_shampoo, 6 use_bubble_shampoo, 7 buy_bubble_soap, 8 build_second_tub, 9 claim_check_in_gift, 10 claim_index_reward, 11 open_a_crate, 12 give_jo_a_pet, 13 visit_market, 14 build_waiting_chairs, 15 build_wood_counter, 16 open_more_crates, 17 find_your_gift, 18 level_up_jo, 19 reach_spa_level_2, 20 open_cat_hotel, 21 build_third_tub, 22 hire_sam, 23 wash_more_cats, 24 upgrade_counter, 25 upgrade_seats, 26 reach_spa_level_3, 27 build_fourth_tub, 28 start_garden. `goals_v1` is the old order and gets no new players: in Creator Hub pick `goals_v2`, or `goals_v3` or `goals_v4` once it runs.

**goals_v3** (switch `crateGoalGone`, issue 4592; Derek, 2026-12-25: "remove the open one crate main quest ... then update the funnels accordingly") takes over from `goals_v2` while that switch is on: 26 steps, the same without 16 open_more_crates and without start_garden, so 16 is find_your_gift and each later step is one number lower (17 level_up_jo to 26 build_fourth_tub). The Garden is out because the Build window does not have it beside the hotel wing, so no player gets that goal. `goals_v2` stops as it starts, because all ten funnels a day are used. A save part way through `goals_v2` never enters `goals_v3` and sends nothing more, which looks like a drop in `goals_v2`: read that one only for players who joined before the switch, and `goals_v3` from the day after it. `health.yml` reads both.

**What counts in goals_v3** (issue 4612; Derek, 2026-12-25: "make sure the funnel following the main story is actually accurate"): a goal counts the moment it is finished, claimed or not, and so does each later goal already finished. So do not lay its steps over `goals_v2`, which counted Claims. Its custom field 1 is the ad campaign's word, as in `goals_v2`. Its players are new ones only: a save that started `goals_v1` or `goals_v2` stays out. Held against `onboarding_v3` and later: `wash_first_cats` comes with the first customer's paid wash, the same moment as `first_coins`, and `first_goal_shown` with `suds_named`, so the drop between them is everyone lost in the whole first customer's wash, eleven onboarding steps in one. After that a goal counts only when every goal before it is done. `onboarding_v4` holds its bold steps the same way, so hire Jo and the goals after it should read close to each other; `onboarding_v3` fills them in from later steps and can read higher. One step is v4's alone: `first_quest_paid` is the first quest's pay, so `wash_first_cats` against it is the players who washed and were not paid.

**goals_v4** (switch `questTen`, issues 4759 and 4940; Derek, 2026-12-27: "keep the main quest less long (ideally around 10 steps ...)") takes over from `goals_v3` while that switch is on: 11 steps, the start and one for each of the ten quests.
- Steps (`GoalFunnelRules.V4_STEPS`): 1 first_goal_shown, 2 wash_first_cats, 3 hire_jo, 4 use_bubble_shampoo, 5 build_second_tub, 6 claim_daily_gift, 7 open_a_crate, 8 give_jo_a_pet, 9 visit_market, 10 reach_spa_level_2, 11 open_cat_hotel.
- It counts as `goals_v3` does: a quest counts once it is finished, paid or not, and only when every quest before it is done. Its players are new ones only: a save that started an older goals funnel stays out.
- Leave out the day the switch goes on, in both. `goals_v3` is not read for any day after it.
- Compare the two only at steps with the same name, and mind the order: the shampoo is 4th here and 6th there, the Second Tub 5th and 8th. Later steps cost less here (`spaEarly`), so more players at Spa Level 2 is the plan, not proof that the list is better. That is the share still playing at 5 and 10 minutes in `playtime_v3`.
- Read the quests here, not in `onboarding_v4`: there a quest that left the list counts as done by itself, and so does everything after `cat_hotel`.
- `health.yml` reads all three.
- Live: `questTen` on since 2026-12-28 15:57 UTC, with `spaEarly`, `questBar`, `questFinale` and `marketLead` (servers of version 126). Read from 2026-12-29. Players still on version 125 servers after a new one show as past every quest in `onboarding_v4`.

**quest_steps_v1** (switch `questSteps`, issue 5135; Derek, 2026-12-29: "make a new funnel that follows the 10 goals in detail") says where inside a quest players stop. It runs beside `goals_v4`, once per new save. Rules in `QuestStepRules`, sent by `QuestStepService`. Custom field 1 is the device, 2 the ad campaign's word.
- Quest 1: 1 first_quest_shown, 2 q1_cat_taken, 3 q1_cat_in_tub, 4 q1_mud_off, 5 q1_foamed, 6 q1_rinsed, 7 q1_brushed, 8 q1_bow, 9 q1_photo, 10 **q1_done_wash_2_cats**.
- Quest 2: 11 q2_shown, 12 q2_helpers_opened, 13 q2_hire_tapped, 14 **q2_done_hire_jo**.
- Quest 3: 15 q3_shown, 16 q3_supplies_opened, 17 q3_has_shampoo, 18 **q3_done_use_shampoo**.
- Quest 4: 19 q4_shown, 20 q4_enough_coins, 21 q4_build_opened, 22 **q4_done_second_tub**.
- Quest 5: 23 q5_shown, 24 q5_daily_opened, 25 **q5_done_daily_gift**.
- Quest 6: 26 q6_shown, 27 q6_crates_opened (the crate window), 28 **q6_done_open_a_crate**.
- Quest 7: 29 q7_shown, 30 q7_pets_opened, 31 **q7_done_give_jo_a_pet**.
- Quest 8: 32 q8_shown, 33 q8_out_in_town, 34 q8_at_the_market, 35 q8_market_opened, 36 **q8_done_market_gift**.
- Quest 9: 37 q9_shown, 38 q9_enough_coins, 39 q9_build_opened, 40 **q9_done_spa_level_2**.
- Quest 10: 41 q10_shown, 42 q10_enough_coins, 43 q10_build_opened, 44 **q10_done_cat_hotel**, then 45 final_scene_seen.
- How to read a drop, by the step it comes before:
  - `shown`: finished the quest before and left before it was paid and the next one came up.
  - `enough_coins`: short of coins, or left while washing for them.
  - `opened`: saw the quest (with the coins there) and never opened its menu, so the way to it is not clear.
  - `hire_tapped`, `has_shampoo`: in the menu and did not find or press the button.
  - `done`: the last tap was not made or did not take, such as Hire with too few coins, shampoo bought and not used, or Build open and nothing built.
- A bold step is never filled in. A step in between is filled in by the next one reached, so a player who gets there another way is no drop. A quest done before its turn counts all at once when its turn comes.
- A menu counts only while its quest is on the card. A build counts as done once it stands: with `buildInstant` off that takes its timer too.
- `event_v1` stops while it is on. Leave out the day it goes on: Roblox counts the ten funnels by the UTC day.
- In words: `health.yml` with `since`, lines "Steps inside the ten quests".

On in live since 2026-12-29 23:27 UTC (version 135); the first whole day is 2026-12-30. On live Spa Level 2 is free, so `q9_enough_coins` always comes together with `q9_shown`: the space between them says nothing.

**claim_wait** (switch `claimWait`, issue 4486) says why a quest is not counted. One custom event a finished main quest: value the seconds it waited in that visit, field 1 the quest's id, field 2 `claimed` or `left`. Many `left` on `wash1` are players who quit with the first Claim in front of them; a high average on `claimed` is a Claim that is not seen.

**build_wait** (switch `buildWait`, issue 4590) says whether a running build makes players leave. Derek, 2026-12-25: "checks if players leave while waiting for a construction, and if so, which construction". A custom event, because all ten funnels are in use. One for each build a player waited on in a visit, sent as that wait ends.
- Value: the seconds waited in that visit. Field 1: the build (`second_tub`, `cat_hotel`, `tub_look1`), or `none` for time with nothing building once the save has started its first build. Field 2: `waited` (the timer ran out with the player there), `skipped` (finished early), `left`, `server_close` (a restart or publish, not the player), `started` (`none` only: the next build began). Field 3: `first_` or `later_` session and the time still on the timer: `0_15s`, `15_60s`, `1_5m`, `5_30m`, `30m_2h`, `2h_up`, or `done`, `none`.
- Which build: Creator Hub > Analytics > Custom events > `build_wait`, filter field 2 = `left`, break down by field 1. How long was left: the same by field 3. Two builds running count as one `left` each.
- Is the build the reason? A long build is nearly always `left`, because nobody stays four hours, so its count alone proves nothing. Divide the `left` count by the summed value (all ends) for the build and for `none`: only a build whose players leave faster than on `none` holds them back. `health.yml` with `since` does this sum, first and later sessions apart, and names the builds.
- A build that was running before the visit counts from the join. Time after the timer, waiting for the tap, is `none`.

**quit_when** (switch `quitWhen`, issue 5114) says at which step new players stand when they leave, minute by minute. Once as a player leaves their first session.
- Value: the number of the last `onboarding_v4` step reached. Field 1 its name, field 2 the minutes band (`first_1_3m`), field 3 what they were doing (`session_end`'s field 1).
- The step is the last one **done**: `cat_taken` with `idle` is a player who took the cat and stopped before the tub.
- In words: `health.yml` with `since`, line "Step reached by those who left in minutes one to three". It has nothing from before its switch went on in live.
- `server_close` is not the player's choice: leave it out.

**leave_where** (switch `leaveWhere`, issue 4763) says where players stand as they leave the game. Derek, 2026-12-27: "track how many players actually leave when outside of spa (that way we can see if it was actually needed)", with the Teleport Spa button taken away (switch `homeGone`). A custom event, because `session_end` has its three fields in use. One as each player leaves; the server reads the place itself, within the last second.
- Value: the seconds the player had been far from their spa in one go, 0 when not far. Field 1: `own_spa`, `hotel` (their own Cat Hotel), `by_own_spa` (just outside, too near for the button), `other_spa`, `town`, `no_spa`, `unknown` (left before their character was seen), `server_close` (a restart or publish, not the player). Field 2: `home`, `far_under_1m`, `far_over_1m`; far is exactly where the button showed. Field 3: `first_` or `later_` session and its minutes, as `session_end`'s.
- There is no expedition place: only pets go on expeditions, the player stays where they are.
- Was the button needed? Creator Hub > Analytics > Custom events > `leave_where`, filter field 1 without `server_close`, `no_spa` and `unknown`, break down by field 2. The share is `far_under_1m` plus `far_over_1m` over all. Take the full days before `homeGone` went on and as many after, with the counts. More `far_over_1m` after it means players got lost in town and the button was needed; no clear change means it was not. A player who only walks out to look round leaves far too, so it is the change that counts, not the level.
- In words from the cloud: `health.yml`, `since` the minute `homeGone` went on in live, line "Left while far from their spa". About a day late, as all custom events are.
- `town_travel` with field 1 `spa` counts the trips to a spa, by the button and by the map together: it falls when the button goes, and what is left is the map.
- Live: `leaveWhere` on since 2026-12-28 04:05 UTC (new servers from version 125 on). `homeGone` on since 2026-12-28 16:08 UTC (version 126), 12 hours after it. No custom event has come from live since 2026-12-24 (issue 4826), so the before may be missing. With `hudQuick` on, as in live, the HUD has no Map button, so walking is the only way home the Studio look found: read the after with that in mind.

**Ad campaigns apart** (switch `adWord`, issue 4363): put one word, `spa`, `cats` or `style`, as launch data on the campaign (Ads Manager > Advanced options, only while it is made). It is then custom field 2 of `onboarding_v3` and `playtime_v3` and custom field 1 of `goals_v2`, `goals_v3` and `goals_v4`: the word, `other` (not on our list) or `none`. A save keeps the word of its first join. The word shows in the link and players can share it, so read it as "mostly this campaign". Saves that began before the switch have no value. A campaign with another theme needs its word added to `AdWordRules.WORDS`, and that build live, before it starts.

## The Shop funnel: shop_v2 in shop_v1's place (switch shopFunnelV2, issue 4711)
Derek, 2026-12-25: "maybe its not tracking properly". `shop_v1`'s `prompt_shown` reads too high: its visit never ended when the Shop closed, so every later prompt in the game (the x2 coins button, the Cat Pass, Finish now, Second Builder, crates, the event machine) counted as the Shop's. Roblox also counts a skipped step as done, so its `tab_viewed` and `item_info` held players who did neither. Its `bought` step was right in the code. Do not compare the two funnels.

One run a Shop visit, field 1 the device. Rules in `ShopTrackRules`, the visit in `Util/ShopFunnel`, from the same reports as `shop_visit` below.

| # | Step | When |
|---|---|---|
| 1 | shop_opened | the Shop shows |
| 2 | item_tapped | the first card tapped: its price, its own window or its "i" |
| 3 | prompt_shown | Roblox's prompt opened for something asked for in this visit |
| 4 | bought | that prompt went through, also when the Shop was closed meanwhile |

- A visit ends when no window is open. The Starter Pack, the Cat Pass and the crate window opened from the Shop belong to it; any other window (Build from the tab row) does not, until the Shop shows again.
- shop_opened to item_tapped is nothing they wanted, item_tapped to prompt_shown is price or doubt, prompt_shown to bought is a cancelled prompt.
- The Starter Pack counts here when its prompt was asked for from the Shop, and in `starter_v1` always.
- `purchase_step` has a third field with the switch on: `shop` or `other`, where that prompt was asked for. Filter field 2 on `cancelled` and break down by field 3 for where prompts are cancelled. A buy whose prompt was not seen in that session (Roblox sent the receipt at the next join) reads `other`.
- Which tabs and which items: `shop_tab` and `shop_tap` below.

## Which Shop tabs players view: shop_visit, shop_tab, shop_tap (switch shopTrack, issue 4610)
Derek, 2026-12-25: "see when people open up store, which tabs they view ... and which ones did they click on". Custom events, because all ten daily funnels are used and tabs have no order. Rules in `ShopTrackRules`. Where: Creator Hub, Analytics, Custom events, pick the event, then Breakdown by a custom field. About a day late.

| Event | When | Value | Field 1 | Field 2 | Field 3 |
|---|---|---|---|---|---|
| `shop_visit` | once a visit, as the last window closes or the player leaves | seconds the Shop was open | tabs seen: `Only Featured`, `All tabs`, `Featured-Codes` and so on | first item whose price was tapped, else the first one looked into, else `none` | the tab it was tapped from |
| `shop_tab` | each tab seen, once a visit | 1 | the tab | `opened_on` or `went_to` | |
| `shop_tap` | each item tapped, once a visit for each way | 1 | the item | the tab | `buy` (asks for Roblox's prompt), `open` (opens its own window), `info` (the "i") |

- The Shop opens on Featured, so nearly every visit has it: a player who came for a code reads `Featured-Codes`, not `Only Codes`.
- In words from the cloud: `health.yml` with `since`, "The Shop, tab by tab": tabs seen, opened and opened on, visits with nothing tapped, prices tapped and from which tab.
- `shop_tap` is the tap, not the sale: `purchase_step` says whether the prompt was granted or cancelled.
- A crate, the CatPass or the Starter Pack opened from the Shop and back is one visit. The device is Creator Hub's platform filter.
- The game names about 90 custom events of Roblox's 100: count them before adding another.
