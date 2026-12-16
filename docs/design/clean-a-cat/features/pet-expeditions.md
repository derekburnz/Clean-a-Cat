# Pet expeditions (issue 3414; build issues 3415 server, 3416 model, 3417 UI)

Derek, 2026-12-16: "rework the entire hotel booking a stay menu, first remove this annoying pop up and have a little station that you can walk up to with a hotel npc cat or human and it opens a menu where you select which pet you want ... like expedition system from other games where you unlock like easy/medium/hard/extreme difficulty ... better rewards and longer time ... success rate based on rarity of pets sent with a max of like 4 pets ... at least 1 cat of a certain rarity ... auto fill where it picks the lowest combination of cat rarities to still get 100% ... cats equip to players/helpers can't be used ... make the selecting pet menu good and the rewards ... cleanly shown as well as the expeditions themes."

Switch `hotelExpeditions` (off by default, needs catHotel). Nothing here is bought with Robux, so it is not a paid random item; odds are still shown. Preferences read: game-and-store, ui-and-look.

## What changes for a player
1. The "Book a hotel stay" card is gone (BubbleRules id `hotel` is cut with the switch on). No menu opens by itself.
2. In the hotel lobby, at the desk spot, stands the Expedition Desk with a guide NPC, Scout Mim (a cat in an explorer hat; the model issue may swap to a human later). A walk-up prompt, "Expeditions", opens the window. The old guest at the desk and room booking stop; a stay already running still ends and is collected as before.
3. Four expeditions, unlocked in order: Easy open at once; each next one opens after 3 successful runs of the one before.
4. A crew is 1 to 4 pets. Equipped pets (slot set: beside the player or a helper), pets already away and pets in another crew cannot be sent; they are not shown in the picker.
5. Success chance = crew power against the expedition's need. Shown as a big percent, with the odds list for the bonus reward, before Start.
6. Two crews may be away at once. Runs use server time, online or away. Collect on the desk window (or the lobby sign) after the time.

## Numbers (tuning keys under `expedition.*`)
Rarity points: Common 1, Uncommon 2, Rare 4, Epic 7, Legendary 12. Stars do not count (a rarity is the whole story; kids read it from the ring colour).
Chance = min(100, floor(100 * power / need)), power = sum of the crew's points. At least 1 pet.

| Expedition | Theme | Time | Need | Requires | Coins | Bonus roll on success (percent) |
|---|---|---|---|---|---|---|
| Easy | Garden Patrol | 10 min | 4 | none | 150 | nothing 70, supplies 30 |
| Medium | Fish Market Run | 30 min | 10 | none | 450 | nothing 40, supplies 30, crate 25, bow tier 5 |
| Hard | Moonlit Rooftops | 2 h | 20 | 1 Rare or better | 1,500 | supplies 25, crate 40, bow tier 15, good crate 20 |
| Extreme | Cloud Island | 8 h | 36 | 1 Epic or better | 5,000 | supplies 10, crate 20, bow tier 20, good crate 50 |

Examples: Easy 100% with 4 Commons. Medium 100% with 2 Rares plus 1 Uncommon. Extreme 100% with 2 Legendary plus 2 Epic (38); 1 Legendary plus 3 Epic is 33 points, 91%.
Pay rail (same one as the hotel, hand washing is 1,764 coins an hour): coins per hour are 900, 900, 750, 625 per crew, two crews at most, so an expedition stays a side income. The bonus roll adds items (crate, bow tier, supplies), never coins on top.
Failure (chance missed): the pets come home safe, no pet is ever lost; pay is 25 percent of the coins and no roll. The word is "Not this time", with the pets shown happy. No timers to skip, no Robux anywhere.

## Auto fill
Picks the crew from the spare pets that reaches 100 percent with the lowest total points, then the fewest pets, then the lowest ids; it must hold the required rarity. If no crew of 4 reaches 100, it fills the best 4 and the percent shows what it reaches. Never picks an equipped or away pet. Pure function `ExpeditionRules.autoFill(spare, expedition)`, tested.

## Window (UI issue 3417)
One window, pink and white (no purple): a theme picture strip across the top (four cards, locked ones show a padlock and "Win 3 Easy runs"), below it the chosen expedition's name, time, need and reward list with percents and pictures, then four crew slots, then the pet picker grid (pet picture, rarity ring and gem, sorted rarest first, a ticked border on the chosen, a "needs Rare" badge when the rule is not met), the chance in one big ring, Auto fill, and Start. Running expeditions sit as two small cards with a time left bar and Collect. Phone: picker scrolls sideways under the slots; tap targets 48 px or more. Result screen: coins in the gold chip, the bonus item big, the pets cheering; no pop-up before it.

## Server (gameplay issue 3415)
Save field `expeditions`: `{ wins: {easy,medium,hard,extreme}, crews: { [slot "1"|"2"]: { key, pets: {ids}, startAt, endsAt } } }` (an old server ignores it; SaveKeep parks a crew it does not know). Remotes `StartExpedition(key, petIds)`, `CollectExpedition(slot)`, state event `Expeditions`; each 1 a second, validated types and ranges, within reach of the desk, save loaded, unlocked, pets owned and spare and no duplicates, 1 to 4, required rarity held. The server rolls success and reward at collect, clears the crew before paying so it pays once. Wins count on success only.

## Station (model issue 3416)
Code places a placeholder desk (a counter, a sign "Expeditions", a cat NPC from the existing staff look) at SpotHotelDesk so the build never waits on the model; the model issue swaps in the finished `CleanACat_Prop_ExpeditionDesk` and `CleanACat_Staff_ExpeditionGuide`.

## Not in this round
Co-op or friend crews, expedition events, Robux to hurry or reroll (never), per-pet stories. Hotel goal order is changed by issue 3379 and is left alone.
