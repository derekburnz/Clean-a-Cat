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

## Board rework (issue 3571, switch `expeditionBoard`; reward fix issue 3572)
Derek, 2026-12-19 7:36 PM ET: "expeditions menu system needs a rework do a deep dive ... on how expidition systems work mobiles games do them a lot also some of the reward details are not described well".

### How other games do it (research 2026-12-20)
- **Genshin Impact** expeditions and **Honkai: Star Rail** assignments: a board of destinations, each showing the item it brings before you pick it; longer runs pay more; a few runs at once; time runs while offline. Both later added one tap to claim every run and send the same team again (Genshin 4.3, Star Rail 2.1), because re-picking the same crew every time was the top complaint.
- **AFK Arena** bounty board: each quest card shows its reward and its needs (a faction, a rarity) as small marks that light up when met; Autofill picks the heroes; one hero per quest.
- **Roblox**, Roll a Pet's ship: destinations list their drops, "Best Crew" fills the crew, "Set Sail", "YOUR SHIP IS BACK!", a results screen with the crew, Collect.
- Common rules: rewards shown as pictures with amounts before the send; a crew's strength shown as one meter; requirements as ticks, not sentences; the time left always in view; claim on the card; send again in one tap; missing never loses anything.

Sources: [Genshin expeditions](https://www.gamepressure.com/genshin-impact/expeditions/z0dad7), [Genshin 4.3 one-click claim and dispatch](https://www.gamerbraves.com/genshin-impact-finally-introducing-one-click-expedition-reward-claim-quick-enhancements-and-more-qol-in-4-3/), [Star Rail assignments](https://www.icy-veins.com/honkai-star-rail/assignments), [Star Rail 2.1 claim all and redispatch](https://sportskeeda.com/esports/5-new-quality-life-feature-updates-honkai-star-rail-2-1), [AFK Arena bounty board](https://theriagames.com/guide/afk-arena-bounty-board-guide/), [Roll a Pet expeditions](https://nerdschalk.com/how-to-send-pets-on-an-expedition-in-roll-a-pet-roblox).

### What was wrong with the first window
The reward chips read "150", "No extra 70%", "Supplies 30%", "A new bow": no word for coins, no amount of supplies, no crate name, no bow name, and a bow roll paid nothing to a player who owned every bow. "Needs 10 power" never said what power was. A miss's pay was not shown. On a phone the crews away and a back crew's Collect sat in a scroll under the picker, cut off; the expeditions were small tabs with emoji.

### The board (one window, three pages, no pop-ups; numbers unchanged)
1. **Board** (opens first): the two crews on top, each a card with the expedition's picture, its name and a time bar ("15 min left"); a back crew turns gold with **Collect** on its own card; a free crew says "Free: pick a trip". Under them the four expeditions as big cards: difficulty paws and word (Easy to Extreme), the picture, the name, the time, the coins with the coin picture, and "+" the bonus pictures. A locked card is grey with a padlock, "Win Easy" and a bar "1/3 wins". A tap on an open card opens its crew page.
2. **Crew page**: Back, the picture, name, level, time and theme line, and the rarity need as a chip ("Needs Rare or better") that turns green with a tick once a pet of it is in. Left: "If they win, you get" the coins, "and one bonus roll:" every bonus as a picture, its name with its amount ("Spa supply x3", "Bubble Crate", "Silk bow", "Royal Crate", "Nothing extra"), one line of what it is where there is room, and its percent; under it "Miss: 112 coins, pets come home safe". Right: the chance bar (pink, butter from 60, green at 100) with the percent; the spare pets, each with the "+%" it adds to this expedition's chance under its face; the four crew slots (a tap takes a pet out); **Auto fill** (lowest rarity mix that reaches 100%; was "Best crew", renamed by Derek 2026-12-21) and **Send**.
3. **Result** (after Collect): "Garden Patrol: Success!", the coins in a gold chip and the bonus picture big, its words, the crew's faces, then **Send again** (the same crew to the same expedition, shown only when every pet of it can go) and **Done**.

The word "power" is gone: a pet's share is shown as a percent of the chance. Two crews stay, so Collect sits on each crew's card rather than a separate Collect all.

### Reward fix (issue 3572, inside hotelExpeditions)
A "bow" roll gives the next bow, or a Bubble Crate when every bow is owned or bows are off (`ExpeditionRules.bowOrCrate`). The state event carries `nextBow`, so the bow row names the bow that would come, or says "Bubble Crate, you have every bow". The result words say "a Bubble Crate" and "a Royal Crate".

### Follow-ups, not in this round
Theme pictures for the four expeditions (model area, Blender package; the board uses existing icons until then). A small mark on the desk when a crew is back, and an experience notification when a long run ends (both need Derek's call on marks and notifications).

## Crews play in the hotel (issue 3907, switch crewPlay)
Derek, 2026-12-22: "also pets in expiditions should appear inside the cat hotel doing activities until their run is done".

- Each pet of a crew is one more guest of the playroom, at its stars: it takes a play spot nobody else holds, walks between spots and does each spot's activity (hotel-life.md). Up to 8 crew pets and 4 room guests share 24 spots.
- When the run's time is up its pets stop playing and wait on the lobby's check-out spots until the player taps Collect; then they are gone from the hotel. The waiting is the thread's pick, not Derek's: it shows a crew is back. Changed 2026-12-29 (issue 5190, switch `crewNoLine`), Derek: "remove the random line of cats at the back in hotel". They now leave the room when the run ends; the desk's red "!" shows a crew is back.
- Only the playroom has play spots, so the smaller hotels (`hotelPlay` off) show no crew pets.
- Looks only: runs, pay, odds, remotes and saves are unchanged, and a crew pet is never a stay.
