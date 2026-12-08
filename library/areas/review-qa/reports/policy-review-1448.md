# Policy compliance review before the go-ahead (#1448)

Review-QA, 2026-12-01, against main at the time of writing. I used the `monetization-policy` and `roblox-policy-compliance` skills and read the code. Roblox changes its rules, so the two items marked "verify" need a look at the live policy pages on launch week.

## Everything sold for Robux

| Item | Type | Random? | What the player sees before paying | Verdict |
|---|---|---|---|---|
| CrateOne, CrateFive (1 or 5 normal crates) | developer product | **yes** | The crate window lists every pet with its chance in %, adding to 100, from `CrateRules.odds`, the same list the roll uses. The buy rows sit in that window, under the list. | OK |
| FinishTier1 to 5 (Finish now) | developer product | no | price and time left | OK |
| StarterPack (3 passes, fixed) | developer product | no | contents and price, 72 h offer | OK, see note 2 |
| 2x Coins, 3x Coins, Second Builder, Golden Sponge, Extra Worker (Lou), 2nd pet slot | game passes | no | name, what it does, price | OK |

Paid random items checks, all met for the crate:
- **Odds:** shown before buying, in the purchase window itself, summing to 100, and they are the roll's own numbers.
- **PolicyService:** read per player on the server (`CrateShopService.readPolicy`). Anything but a clear "not restricted" hides the Robux rows, and earned crates stay.
- **Currency:** coins never buy a crate, and no product sells coins, so nothing random is bought with currency that Robux can buy.
- **Behaviour:** no trading, no luck boosts, no pity counter, and the player opens each crate with their own tap. There are no near-miss teases.

## Maturity questionnaire (`docs/growth/maturity-questionnaire-answers.md`)
The answers match the build. Paid random items is "Yes", plus the PolicyService "Yes", which is right for the crate. Worker names go through `TextService:FilterStringAsync` (`StaffNameService`), as do feedback notes. One answer to keep an eye on: the "smell" wash step (`bubbleBath`, held off in dev) is a soap bath with no stink effect, so it is not crude humor. If a smell joke is ever added, recheck that answer.

## Links and wording
- **Links:** player-facing text has no off-platform link (Discord, YouTube, socials, URLs). The only outside call is NotifyService to Roblox's own notifications API.
- **Wording:** there is no "hurry", "only N left", "last chance" or "limited time" in player text.

## To fix or decide before the go-ahead
1. **Launch sale strike-through (launchSale), my main finding.** On launch day the "regular" price has never been charged on live. A struck-through "was" price that no one ever paid is a former-price claim with no former price, and that is the kind of discount the dark-pattern rule and Roblox's Advertising Standards both warn about. My earlier note (go-live checklist, line 47) only asked for a real end date, which isn't enough. Options, recommended first:
   - (a) Keep `launchSale` off at launch, and sell at the regular price for a while before any sale.
   - (b) Show "Launch price" with no struck price.
   - (c) Keep it as built and accept the risk.
   This is Derek's call (Growth owns the page). Verify against https://create.roblox.com/docs/production/promotion/comply-with-advertising-standards.
2. **Starter Pack "Ends in" chip.** The offer is real: 72 h from first join, it never restarts and shows no seconds, so it is not a fake timer. It is still a countdown on a paid offer shown to young players. I'd turn `starterNoClock` on for launch rather than wait for its split test.
3. **Gift stand: keep `giftGroupOnly` on whenever `giftStand` is on.** With it off, the free pet is given for a favourite, and rewarding favourites or likes is what Roblox discourages. With it on, only the group join is rewarded, and the like and favourite asks carry no reward. Verify group-join rewards against the current rules on launch week (DevForum: https://devforum.roblox.com/t/is-rewarding-players-for-liking-favoriting-a-game-allowed/2926286).
4. **Live product and pass ids are still 0.** Nothing can be sold on live until store-setup makes them on promotion day. That's expected, but after promotion run #1236's purchase test on live once, with Derek.

## Not checked here
Real purchases (receipts, idempotent grants, saves) need a person and Robux: that is #1236 on dev. Asset moderation (images, meshes, audio) is per upload and not part of this review.

## Launch-week check of the two "verify" items (Review-QA, 2026-12-05)
1. **Launch sale strike-through.** Roblox's Advertising Standards (help article 13722260778260, change log last entry 2024-07-01) have no rule on sale, former or struck prices. They cover ads shown to players 13 and up ("no deceptive or unrealistic claims"), and an in-game shop label is not an ad. The Community Standards ban "selling items with misleading or inaccurate descriptions". So nothing on Roblox's pages forbids `launchSale` as built. Derek decided on 2026-12-02 to keep it. What keeps it honest: the struck price must be the real regular price players pay once the sale ends, and the sale needs an end date set on promotion day and never extended (go-live checklist line 50). No change asked.
2. **Gift for a group join.** The Community Standards (Roblox Economy) ban "offering payment in Robux for ... joining groups". The gift stand gives an in-game pet, not Robux, so a group-join gift is allowed. Rewarding favourites or likes is still not named anywhere; the only guidance is DevForum opinion. Keep `giftGroupOnly` on whenever `giftStand` is on (dev has both on). The like row's "A gift either way" (Derek, 2026-11-26) gives the coins whether or not the player likes, so it rewards no like.

Result: both items checked, nothing new blocks launch. 1448 still waits on Derek only for the maturity label and questionnaire.
Sources: https://en.help.roblox.com/hc/en-us/articles/13722260778260-Advertising-Standards, Roblox Community Standards (Roblox Economy and Cheating and Scams sections), https://devforum.roblox.com/t/boundaries-of-in-game-rewards/3051700.
