# Analytics events for each new piece (2026-11-25 ET, Growth-Agent)

For issue #530 and Gameplay-Engineer. Funnel name stays `onboarding_v1`; these are side events. Server side only, at most 3 custom fields each (the order below), no per frame logging, each name stable. Log the minute any event is added so reads can split on it.

| Event | Fires when | Fields |
|---|---|---|
| wash_done | a wash finishes | dirt_level (1 to 4), steps, seconds |
| cat_lost | a cat leaves with an empty heart bar | dirt_level, rarity |
| worker_hired | a worker is hired | worker (jo, sam, lou), where it was asked (`recap` the result card, `window`), minutes_in_session |
| visitor_result | a special visitor is washed or missed | outcome (washed or missed), first (true or false) |
| crate_earned | a crate is given | source (visitor, quest, checkin) |
| crate_opened | a crate is opened | source (earned or bought), rarity |
| quest_done | a quest is finished | kind (daily or weekly) |
| checkin_claimed | a check in day is claimed | day (1 to 7) |
| ask_shown | an ask appears | ask (raw id from `AskRules.IDS`, see update) |
| ask_answered | the player answers | ask, answer (yes, no, closed) |
| gift_claimed | the free pet is claimed | favourite (checked true), group (checked true) |
| shop_opened | the shop is opened | from (button or pack_button) |
| purchase_step | each step of a buy | product, step (prompt, cancelled, granted), place (shop or other, switch `shopFunnelV2`) |
| skip_offer_seen | a Finish now button is first shown for a build | tier |
| skip_bought | a skip is bought | tier, first_long_build (true or false) |
| skip_credit_used | a skip credit is used | tier |
| pack_offer_shown | the starter pack button first shows for a save, once per save, from about 2:45 of play (the 72 hour clock itself starts at first join) | none |
| pack_bought | the pack is bought | hours_since_start |
| pack_expired | the pack clock reaches zero | none |

Notes
- Count fields in review: a fourth field is dropped silently.
- Never log player names or ids in event fields.
- `purchase_step` product names are internal names, not prices, so prices stay out of the repo.

## Day 2 return: skip buyers versus those who wait
- Read once each group has several hundred players who reached day 2. Under that, it is a direction only.
- Groups: skippers of the first long build, skippers of other builds, never skipped. Judge D1 and D2 from Creator Hub plus the `skip_bought` flag.
- Buyers differ from non buyers (more engaged), so a lower return for skippers of the first long build is a signal to look at, not proof. Compare with players who reached the first long build and waited.
- Tell Derek if skippers of the first long build return clearly less. A switch turns the first long build skip off.

## Update 2026-11-27 (Growth-Agent)
All 19 events above exist in the game code on main (checked by searching `src` for each name). The `ask` field is the raw ask id from `AskRules.IDS` (`src/shared/AskRules.luau`): notify, checkin, gift, favourite, bubble, menu_index, menu_quests, menu_helpers, menu_build, and the like asks. `starterButton` is quiet and never logged (its own event is pack_offer_shown). At most 60 ask events a visit, and only known ids, so an id missing from `AskRules.IDS` is dropped silently.

Gap for Gameplay-Engineer: the like asks need their own ids so the read can split them: `likeAsk` (a good moment) and `likeAskPurchase` (after a buy), plus `likeHowTo` for the how to like pop up (issue 869). Add moment ids only if the first read shows a gap.

Read rule: like percentage with its vote count and date weekly, ask_answered per id, purchase asks read separately.

## Update 2026-12-03 (Growth-Agent)
| Event | Fires when | Fields |
|---|---|---|
| supply_bought | a pack of a spa supply is bought with coins (issue 5416) | item (the supply id), where it was asked (`recap` the result card, `window`) |
| supply_used | a spa supply is used (switch `spaSupplies`, issue 1615, PR 1646). Not sent since `countQueue` (issue 5415): nobody read it | item (the supply id) |
| supply_earned | a reward adds uses of a supply (`spaSupplies`, PR 1664); the event value is the uses added | item (the supply id), reward (dailyAll, weeklyAll, checkin, milestone) |

The same PR logs a coins sink for each supply bought, with the supply id as the sku, so a read can set supplies against other coin spends. PR 1664 also logs a coins source `supply_over` for coins paid when a reward would take a supply past 99 uses. Read note: `supply_earned` can carry a value of 0 when the whole reward went to coins because the player was already at 99, so count uses by summing values, not by counting events.

## Update 2026-12-05: friend invites (issue 1776, Growth-Agent)

For the invite button and friend bonus in #1776. Events are planned before the build, so the first read has a baseline. Server side, at most 3 custom fields, and never a user id in a field: the inviter's id is used to grant a gift, never logged.

| Event | Fires when | Fields |
|---|---|---|
| invite_shown | the invite button is first shown to a player this session (`CanSendGameInviteAsync` returned true) | none |
| invite_opened | the player taps the button and Roblox's invite window opens | from (hud, or a later spot) |
| invite_sent | Roblox's invite window closes (`SocialService.GameInvitePromptClosed`); the event value is how many friends were picked, 0 when none | none |
| invite_join | a player joins with `GetJoinData().ReferredByPlayerId` set | inviter_here (true or false), new_save (true or false) |
| invite_gift | a thank-you gift is granted (only if step 4 ships) | who (inviter or invitee) |

Reads: the share of players shown the button who open it, the share who send at least one, and joins with `inviter_here` true per 100 players. Compare D1 of invited new saves against other new saves; give the player count and say when it is too few. `invite_sent` counts by summing values, not events.

Policy check for step 4 (official pages read 2026-12-05: [invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts), [Friend Invite Reward System](https://create.roblox.com/docs/production/promotion/referral-system)):
- Roblox has its own referral system and allows rewards for inviters and invitees. A one-time gift is fine for our young audience if it pays only for a friend who joined, never for sending invites.
- Pay once per invitee, keyed on the invitee's save, as Roblox's own sample does, and cap what one inviter can earn (Roblox's banner shows "up to 3 rewards per inviter" as an example; we suggest 3 a week).
- The invitee plays a few minutes before either gift, which stops quick alt-account joins.
- Roblox's referral banner (Creator Hub, Engagement, Referral Rewards) must describe exactly what the game grants. It needs the game to be live for at least a day, and Derek sets it up because it is account work.
- The gift is coins or a cosmetic. It must never be anything Robux can buy and never random, and inviting never unlocks progress.
- If the inviter is on another server, the gift waits for their next join. Writing straight into another player's save would break its session lock.
