# Cat Cafe stations, stands and models: what Clean a Cat takes

Design task thread, 2026-12-08, issue 2334. Derek: "Go through Catch a Cat Cafe library and repo and see what else we might be able to take, especially models for stations", then "a lot of the models from the Catch a Cat Cafe are way more polished", and his list: carts with cats, leaderboards, advent calendar, background and ambient models, the Codes stand, the Feedback stand and "the group reward stand for the cat on top of it ... make this one even better ... put a red exclamation mark on it like they do, and have it auto open".

Catch a Cat Cafe is Derek's own game, so models, code and ideas are free to copy. This page follows [cat-cafe-lessons.md](cat-cafe-lessons.md), which covered systems; this one covers stations, stands and models. The Shop screen itself is issue 2335 and is not covered here.

## What was read
- `derekburnz/Cat-Cafe`: `assets/cat-cafe/blender/` (142 generators and their README), `games/cat-cafe/src/shared/WalkUp.luau`, `shared/Codes.luau`, `shared/FeedbackStand.luau`, `client/Controllers/WalkUpController.luau` and `CodesController.luau`, `server/World/WalkUpCircles.luau`, `client/Effects/Codes.luau` and `Bellhop.luau`, and the design docs town-layout-v3, starter-cat, camp-stations, camp-extras, late-stations, day-cart, mystery-market and leaderboards.
- `derekburnz/Roblox-Asset-Library`: `models/stations/`, `models/filler/`, `models/areas/`, `models/npcs/`, `models/blender-generators/`.
- `derekburnz/Cat-cafe-library`: file list and the advent and station notes.
- Ours: `assets/clean-a-cat/rbx/`, `shared/TownPropRules.luau`, `TownMapRules.luau`, the stall, feedback, gift and street dress controllers, `features/town-map.md`.

**How the models were compared.** By counting parts and colours in each Rojo model file and reading each generator's description. No renders were looked at in this pass. A model thread must lay each pair side by side on a contact sheet before a swap merges.

## 1. The gap in numbers
Both games build models the same way (Python generators in Blender, exported as part built `.model.json` files), so a Cat Cafe model drops into our Rojo tree with no upload.

| Job | Ours | Parts | Cat Cafe's | Parts |
|---|---|---|---|---|
| Codes stand | `CleanACat_Prop_CodeStall` | 28 | `CatCafe_Street_CodesCat` | 219 |
| Group reward stand | `CleanACat_Prop_GiftStand` | 53 | `CatCafe_Street_BellhopStand` | 404 |
| Feedback stand | `CleanACat_Prop_FeedbackStand` | 23 | `CatCafe_Town_FeedbackStand` | 167 |
| Leaderboards | `CleanACat_Prop_Leaderboards` | 76 | `CatCafe_Town_LeaderboardRow` | 300 |
| Limited stock stall | `CleanACat_Prop_TravelStall` | 76 | `CatCafe_Square_MysteryCart` | 642 |
| Ideas board | `CleanACat_Prop_IdeasBoard` | 20 | `CatCafe_Street_ThanksBoard` | 179 |
| Event stall | `CleanACat_Prop_EventBooth` | 160 | `CatCafe_Snowglobe_Stall` | 144 |
| Advent calendar | a card only, no model | 0 | `CatCafe_Square_AdventBoard` | 510 |
| Fountain | inside `CleanACat_Area_TownRing` | | `CatCafe_Square_Fountain` | 318 |
| Far backdrop | `CleanACat_Area_Backdrop` | 669 | `CatCafe_Town_Backdrop` | 1,019 |
| Townsfolk and customers | `CleanACat_NPC_Townsfolk_*` | 45 | `CatCafe_NPC_Customer_*` | 44 to 62 |

Reading: our town stands have a fifth to a tenth of the detail of Cat Cafe's. Our event booth, people and pets (120 to 190 parts) are level with Cat Cafe and need no swap. The other difference is that every Cat Cafe stand has **a keeper cat with hinged pieces** (head, eyes, ears, tail and front legs are each their own pivoted part), so the cat blinks, flicks its ears and tips its cap. That is the polish Derek names in "the carts and the cats with them".

## 2. The walk-up rule (the Codes stand's auto open), to copy
Cat Cafe started with the Codes Cat's circle and then moved every station to the same rule (`shared/WalkUp.luau`, pure and unit tested, 378 lines). A ProximityPrompt is Roblox's floating "press E" pill; Cat Cafe took the pill away from every station that has a floor ring.

| Rule | Value in Cat Cafe | Source |
|---|---|---|
| The mark | A glowing ring on the floor in front of the stand, touching its front, in the stand's own colour, with the stand's icon lying in the middle | `WalkUpCircles.front`, `ICON_SHARE 0.42` |
| Ring size | Radius 8 studs. It began at 4, went to 6 and then 8: Derek asked for bigger each time. On the Town Square it is drawn and reached at 0.7 of that (5.6) | `FRONT_RADIUS`, `Config.CodesCircleRadius`, `TOWN_SCALE` |
| Opens | When the flat distance from the character to the ring's centre is at or under the radius | `WalkUp.inside` |
| Closes | Past the radius plus 2 studs (the Codes box: plus 1), so standing on the edge never flickers | `LEAVE_EXTRA` |
| Wait before opening | None. A 0.3 second wait was tried and Derek rejected it ("feels laggy it should be instant") | `DWELL_SECONDS = 0` |
| How often it looks | Every 0.05 seconds on the client | `POLL_SECONDS` |
| Cooldown | None. Instead: only a step in from outside opens it. Spawning or landing inside a ring opens nothing, and a window closed by hand stays closed until the player walks out and back in | `WalkUp.step` |
| Never opens | While another window is open, or the player is busy (in Cat Cafe: a catch, a rescue, carrying, flying, the intro). With retry on, it opens as soon as the player is free and still in the ring | `blocked`, `retry` |
| Two rings | Rings shrink until 1 stud of floor shows between them; where they still touch, only the nearer one opens | `apart`, `RING_GAP` |
| The prompt | Removed when the stand has a ring (reach set to 0); it comes back if the ring is missing, so a stand is never left with no way in | `promptReach` |
| Server | Every window still checks its own range on the server (feedback: 20 studs from the stand). The ring's far edge stays 2 studs inside that range | `EDGE_SLACK`, `FeedbackStand.RANGE` |
| Counting | Each open is counted as a station open, by ring or by prompt | `StationOpened` |
| Codes safety | One redeem try per 2 seconds; 5 wrong codes in 60 seconds lock the box for 60 seconds; codes are trimmed and lowercased on the server | `Config.CodeWrongLimit`, `CodeWrongWindowSeconds` |

**What it opens.** In Cat Cafe the ring opens a small code box. For us (Derek, issue 2335): the Codes stand's ring opens the Shop on its Store view, with the Codes tab visible in the left rail, so the player sees the store first.

**Our rule.** "No menu opens by itself" stays for the first session, the spa and the HUD. Walking into a marked ring is the player's own step, the same as pressing a button, so town stands may open on it. Derek asked for it on the stall (issue 2320), the Codes stand and the group stand. Conditions: the ring is always drawn so the cause is visible, nothing opens during a wash or while a cat is carried, and walking away closes it.

**Build it once.** Today each of our stands makes its own prompt (`TownStallController`, `FeedbackStandController`, `GiftController`, `StreetDressController`). Port `WalkUp.luau` and the ring drawing as one shared module and give each stand one line (its window and its ring colour), behind one switch. Issue 2320 builds the stall's proximity open first; it should use this module or be folded into it, so there are not two versions.

## 3. Every Cat Cafe station and stand
Calls: **Pick** (file an issue now), **Later** (good, not before launch), **Skip**.

### Town Square
| Station | What it does | How it opens | Model | Call | Why |
|---|---|---|---|---|---|
| Bellhop stand (group reward) | A free cat for joining the group, sitting on a hotel luggage cart on a red carpet dais with velvet ropes and a lit FREE CAT sign. The cat rings its bell, tips its cap as you come near and leaps to you on the claim | Card opens within 12 studs; server checks the group | `CatCafe_Street_BellhopStand` (`bellhop.py`) | **Pick, first** | Derek's "pretty good selling point". Our free pet for the group join already exists (`giftGroupOnly`); it needs this stand. See section 4 |
| Codes Cat | A red post office kiosk with a cat in a postman's cap behind the desk and a ticket in its ring | Ring, radius 8 | `CatCafe_Street_CodesCat` (`stations.py`) | **Pick** | Ours is 28 parts with a hand prompt. Needed by issue 2335 |
| Feedback stand | A red post box, a FEEDBACK board and the Postie Cat on a stack of parcels | Ring; opens straight on the text box. The cursor goes in only after a keyboard player stands still, so a held W never types "www" | `CatCafe_Town_FeedbackStand` (`feedbackstand.py`) | **Pick** | Derek named it. Ours is 23 parts |
| Leaderboard row | Three framed chalkboards on a brick plinth, each with a crest (book, clock, coin), planters and lamps at the ends | World screens, nothing to open | `CatCafe_Town_LeaderboardRow` (`leaderboards.py`) | **Pick** | Derek named it. Model swap only; what the screens say is issue 2322 |
| Mystery Market cart | Juniper, a hooded travelling cat, with a covered cart under a lantern; one featured item a week | Ring | `CatCafe_Square_MysteryCart` (`mysterymarket.py`) | **Pick** | It is the stand our Travelling Stall was copied from (cat-cafe-lessons.md). The best cart with a cat; ours is 76 parts |
| Advent board | A green board with 24 numbered doors that swing open on hinges, a prize spot behind each, a lit star on top | Prompt at the board | `CatCafe_Square_AdventBoard` (`advent.py`) | **Pick, date bound** | Derek: "Model and usage works". Ours is a card with no place in the world. See section 5 |
| Thank You board | A wooden board with a screen of credit rows, an idea bulb and planters | World screen | `CatCafe_Street_ThanksBoard` (`thanksboard.py`) | **Pick, small** | Same job as our Ideas board (20 parts). Model swap only |
| Fountain, benches, lamps, gardens, bunting, sign arch, update poster | The square's dressing | | `CatCafe_Square_*` in `models/filler/` | **Pick, into issue 2324** | The parts list for the town quality pass |
| Day Cart | The daily coin shop on a wooden market cart with an awning | Ring | `CatCafe_Town_DayCart` (`daycart.py`) | Later | A second cart look, for a later stand or a second stall |
| Decor stand | A small display table showing real items beside the shop that sells them, with an arrow | None, a signpost | `CatCafe_Square_DecorStand` (`decorstand.py`) | Later | Good idea: show the goods beside the stand. Use it when a stand's stock is not clear |
| Golden Fish Market | A fishmonger's stall with a cat shopkeeper; the premium currency shop | Ring | `CatCafe_Street_FishMarket` (`market.py`) | Skip | Our Shop is a menu and the Codes stand opens it |
| Night dealer's cart | A food cart that is out only at night | Ring, only at night | `CatCafe_Street_DealerCart` | Skip | We have no night |
| Spin Wheel | A free daily spin | Ring | `CatCafe_Street_SpinWheel` | Skip | Another chance list for little gain (cat-cafe-lessons.md) |
| Arcade cabinet | The Mouse Dash mini game | Ring | `CatCafe_Town_ArcadeCabinet` | Skip | No mini game planned |
| Cat Cannon | Travel to the catching areas | Ring all the way round it | `CatCafe_Square_Cannon` | Skip | Our map button travels |
| Index boards | One per area, opens the Index on that area's page | Small ring, radius 5.5 | `boards.py` | Skip | Our Cat Index is a menu with no areas |
| Pity sign, Rally board | Event and luck signs | World screens | `pitysign.py`, `rally.py` | Skip | Tied to Cat Cafe systems |

### Event stalls
| Station | What it does | Model | Call | Why |
|---|---|---|---|---|
| Snowglobe gift stall | The Christmas shop in a currency earned by play | `CatCafe_Snowglobe_Stall` | Skip | Our Event Booth does this and is as detailed (160 parts against 144) |
| Harvest stall, Cherry stall | The same for other seasons | `CatCafe_Harvest_Stall`, `CatCafe_Cherry_Stall` | Later | Take when we plan those seasons |
| Cocoa stand | A snowy drinks stand | `CatCafe_Camp_Snowy_CocoaStand` | Later | A ready prop for the winter town |

### Camp stations (out in the catching areas)
Yard Sale stall, Lost and Found booth, Picnic station, Garden Nursery, Mystic Pool, Fishing Hut, Rummage Bin, Hoard Chest, Dragon Keep, Fusion Observatory, Relic Museum, Ticket Booth and Oasis Spa. All open by a ring fitted to the camp floor. **Skip as stations:** each belongs to a catching area or a cat fusing system we do not have. Two things are worth taking:
- **The shared red "!"** (`UI/Components/ReadyBang.luau`, camp-stations.md section 1). **Pick.** One rule for every stand: it hangs 2 studs over the stand's sign on an attachment named `BangAnchor`, only the player who has something to claim sees it, it goes the moment they claim, it bobs 1 stud every 2 seconds and stands still with Reduce Motion. Derek's complaint in issue 2318 was a "!" that led to something a menu already does; this rule keeps the "!" for a real unclaimed reward only.
- **Oasis Spa** (`CatCafe_Camp_Desert_OasisSpa`). Later: a spa themed model that may suit a late spa build. Model thread to look before making a new one.

## 4. The group reward stand replaces the free gift stand
Issue 2318 removes our town gift stand because its "!" only led to the Gift card, which the menu already opens. That is right for the stand as it is. The new stand takes the same spot (`Spot_Gift`) with one clear job:

- **One offer:** the free pet for joining the group (the reward that `giftGroupOnly` already pays; Roblox lets the server check a group join). The like, favourite and Free gifts rows stay in the menu only.
- **The pet sits on top**, 1.5 times its size, alive: it breathes, blinks and waves as a player comes near, and on the claim it hops off the stand to the player and fades back for everyone else (`Effects/Bellhop.luau` is the pattern).
- **Make it cooler than Cat Cafe's:** keep the round carpeted dais, ropes and lit sign, swap the luggage cart for a gift plinth in our colours, add a slow turning star and soft sparkles above the pet, and a picture sign (the pet, a plus, the group picture) so it reads without words.
- **Red "!"** by the shared rule: shown until this player has claimed, never after.
- **Auto open** by the walk-up ring: the card shows the pet, what it does and two buttons, Join the group and Take me home. After the claim the card says the pet is already home and the ring stops opening it.
- **Switch:** a new one (suggested `groupStand`), off by default, with its go-live file. It is not in the first minutes: the stand is out on the square, and the "!" shows only after the tutorial ends.

So issue 2318 goes ahead as written, and this stand follows as its replacement.

## 5. Advent calendar
Cat Cafe's is a place in the world: a board on the square with 24 real doors, each on its own hinge, gold doors on the big days and the prize shown in the nook behind an opened door. Ours is `AdventCard` with `AdventRules` (24 doors, missed days grey, door 24 the star). Issue 2337 fixes why the card does not show and restyles it. The pick here is the **board on the square**: place `CatCafe_Square_AdventBoard` recoloured, its ring opens the card, doors the player has opened swing open on the board for that player, and the red "!" shows while today's door is unopened. It is 8 December, so this is worth doing only if it can be on dev within about two days; otherwise the card alone (issue 2337) carries this year and the board waits for next December.

## 6. Other models: where ours fall short and what to swap
| Group | State | What to do |
|---|---|---|
| Town stands | Far behind (section 1) | The swaps in section 7 |
| Keeper cats at stands | Ours float or are blocky (issue 2323) | Use the hinged sitting cat pattern (`CatSeat` attachment, pieces Head, Tail, LegF1, LegF2) so the effects code can move them |
| Town ground and dressing | Derek: poor (issue 2324) | Fountain (318 parts, cat statue, sitting rim), ring of benches, lamps with bunting lamp to lamp, garden beds, sign arch, a paw print in the paving |
| Background | 669 parts against 1,019 | Cat Cafe's backdrop plus its eight town buildings (`townbuildings.py`: bakery, townhouses, grocer, clock house and more, about 190 parts each) behind the ring, so the edge of the map reads as a town and not a wall |
| Filler props | We have few | The asset library has 382 filler models: 152 decorations, 78 signs and boards, 49 plants and trees, 38 fences and paths, 33 lights, 32 street props. Pick from these before modelling anything new |
| People, pets, event booth, spa stations | Level with Cat Cafe | No swap |
| Cats | Not compared one by one in this pass | Covered by issue 2323 |

**How to bring a model in.** Copy the `.model.json` from the asset library into `assets/clean-a-cat/rbx/`, rename `CatCafe_` to `CleanACat_Prop_`, recolour through the generator in `models/blender-generators/` with our palette, and remove words that name Cat Cafe. Keep the attachments (`PromptAnchor`, `BangAnchor`, `CatSeat`). Check the phone budget before merging: the town's worst view stays under 200,000 triangles (style guide, issue 1490), where a block is 12 triangles, a cylinder about 90 and a ball about 430. Six stands of 200 to 600 mostly block parts fit; count the round parts.

## 7. Picks in order, for follow-up issues
| # | Pick | Area | Depends on |
|---|---|---|---|
| 1 | Shared walk-up module: floor rings, open on step in, close on walk away, the rules in section 2, one switch. First users: stall, Codes stand | gameplay | folds in or follows issue 2320 |
| 2 | Shared red "!" for stands (the ReadyBang rule) | ui | |
| 3 | Group reward stand model: dais, plinth, lit picture sign, the free pet on top with hinged pieces | model | |
| 4 | Group reward stand behaviour: card, ring, "!", claim hop, new switch | gameplay, then motion-fx for the pet's motion | 1, 2, 3, after issue 2318 |
| 5 | Codes stand model: the Codes Cat kiosk in our colours with a keeper cat | model | used by issue 2335 |
| 6 | Advent board on the square: model, ring opens the card, doors swing for opened days | model, then gameplay | issue 2337; only if on dev by about 10 December |
| 7 | Travelling Stall model: the Mystery cart with its keeper cat | model | issue 2323 for the cat |
| 8 | Leaderboard row model: three crested boards on a plinth | model | issue 2322 for the screens |
| 9 | Feedback stand model with the Postie Cat, and the ring opens straight on the text box | model, then ui | 1 |
| 10 | Town dressing and background kit from Cat Cafe, as the parts list for issue 2324 | model | add to issue 2324, no new issue |
| 11 | Ideas board model from the Thank You board | model | |

Later: Day Cart, decor display stand, Cocoa stand, Harvest and Cherry stalls, Oasis Spa. Skipped: Fish Market, night dealer, Spin Wheel, arcade, cannon, Index boards, camp stations.

## Economy and safety
No new faucet, sink or price. The group stand pays the pet that the group join already pays. Nothing here is sold for Robux, nothing is random and no stand shows a countdown. The walk-up ring changes how a window opens, not what the server allows: every window keeps its server range check and rate limit.

## Open for Derek
1. Town stands open when you step into their ring (not in the spa, not in the first minutes). Pick: yes.
2. The group reward stand takes the free gift stand's spot once issue 2318 has removed the old one. Pick: yes.
3. Advent board on the square this year only if it can be on dev by about 10 December, else the card alone. Pick: try, with the card as the fallback.

Template: yes for the walk-up ring and the red "!" rule; no for the models.
