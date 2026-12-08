# Build and upgrades catalogue (draft, 2026-11-30)

**Update 2026-11-30, Derek: "go with all suggestions you recommend".** Growth's review (issue 1369) is applied:
- Part 1 is in dev: PR 1376, switch buildCatalogue. Tips are capped at +20% in all, and heart bars at +30%.
- PR 1381 makes the Garden 20 h and the Fish Tank 800 coins for 8 h. That gives a new player one long build to buy by minute 45.
- No build takes longer than 20 h. The Rooftop Sun Deck costs 45,000 coins.
- Hand step speed bonuses (Rinser, Washer) are capped at 30% in all.
- Rows 11 and 13 merged into Rinser (20) and Counter (22).
- The Spa Sign uses the station slot.
- The VIP Room is out of the game (noVipRoom, Derek 2026-11-27).

Draft for Derek to look over. Gameplay-Engineer wrote it; Design-Agent owns the final numbers in tuning.md. Everything below would ship on dev first, behind switches.

**Why the card was empty:** the `builds`, `stations` and `toolsBoard` switches had never been turned on in dev. With them on, the entries already built (rows 1 to 10 below) fill the card. Everything marked **New** is to be built.

**How the numbers are set:** early on a player earns about 20 to 30 coins a cat, which is about 1,500 coins an hour of play. Later, with workers and better tools, it is about 4,000 to 8,000 an hour.
- Cheap builds take seconds to minutes, so a new player sees the loop at once.
- Mid builds take 20 minutes to 4 hours: a reason to come back later the same day.
- Big builds take 8 to 24 hours: a reason to come back tomorrow.
- Every timed build can be finished early with Finish now (Robux). No build is ever needed to keep playing.

Each entry gives what it is, where it goes, what it gives, its cost and its build time.

## Stations (inside the spa, the wash itself)

| # | Build | What it is | Bonus | Cost | Time | Status |
|---|---|---|---|---|---|---|
| 1 | Brush Table | A small table with brushes by the tub | +2 coins a cat | 40 | 10 s | Built |
| 2 | Blow Dryer | A stand dryer for wet cats | Wet cats can be finished; +5 coins a cat | 75 | 1 min | Built |
| 3 | Bubble Bath | A foamy tub add-on | +1 wash step that pays more | (WashDraft) | (WashDraft) | Built, held for later |
| 4 | Pawdicure Stool | A stool for claw trims | Claw step pays more | (WashDraft) | (WashDraft) | Built, held for later |
| 11 | **Rain Shower Head** (New) | A big brass shower head over the tub | Rinse step 20% faster | 900 | 20 min | New |
| 12 | **Warm Towel Rack** (New) | A heated rail of fluffy towels | +10% stars on wet cats (dry step faster) | 1,800 | 45 min | New |
| 13 | **Marble Counter** (New) | A premium white marble front counter with gold trim | +5% tips from every customer, and the counter looks premium | 6,000 | 3 h | New |

## Tubs (more cats at once)

| # | Build | What it is | Bonus | Cost | Time | Status |
|---|---|---|---|---|---|---|
| 5 | Second Tub | A second clawfoot tub | A helper can wash while you do; faster refill | 60 | 15 s | Built |
| 6 | Third Tub | Third tub | Faster refill, +2 coins on hand-washed cats | 1,000 | 30 min | Built |
| 7 | Fourth Tub | Fourth tub | The same again | 5,000 | 4 h | Built |

## Rooms and big builds (come back tomorrow)

| # | Build | What it is | Bonus | Cost | Time | Status |
|---|---|---|---|---|---|---|
| 8 | Cat Hotel | Opens the back wall into a cosy two-room hotel | Cats stay 1, 4 or 8 h and pay while you are away | 1,500 | 20 min | Built |
| 9 | Hotel Rooms 3 and 4 | Two more rooms | More stays at once | 3,000 / 8,000 | 30 min / 1 h | Built |
| 10 | Garden | A back garden with grass, a pond and cat toys | Tip jar holds 12 h, not 8, and fills 25% faster; pets play there | 25,000 | 20 h (24 h before buildCatalogue) | Built |
| 14 | **Front Garden** (New) | Flower beds, a little picket fence and a bench at the front door | Waiting customers' heart bars last 15% longer | 2,500 | 1 h | New |
| 15 | **Spa Sign** (New) | A big lit "Clean a Cat" sign over the door, in three tiers (wood, neon, gold) | Each tier: +5% chance a customer brings a rarer cat | 800 / 4,000 / 15,000 | 10 min / 2 h / 8 h | New |
| 16 | **Grooming Room** (New) | A side room with a mirror, a grooming chair and bows on the wall | Unlocks a "Style" step: +15% pay on Rare and better cats | 12,000 | 8 h | New |
| 17 | **Cat Café Corner** (New) | Little tables where waiting owners sip tea | Customers wait with no grumpy face for the first half of their bar; +1 bench place | 9,000 | 6 h | New |
| 18 | **Rooftop Sun Deck** (New) | Deck chairs and cat beds on the roof | Pets level 25% faster while you are away | 45,000 | 20 h | New |

## Upgrades in one slot (tiered, the slot steps up after each buy)

| # | Upgrade | Tiers | Bonus each tier | Cost per tier | Time | Status |
|---|---|---|---|---|---|---|
| 19 | Bow | Ribbon, Silk, Satin, Golden | +2, +4, +7, +12 coins a cat | free / 150 / 600 / 2,000 | instant | Built (tierSlots shows it as one slot) |
| 20 | **Rinser** (New) | Hand jug, Hose, Rain Shower, Spa Jets | Rinse 15% faster a tier | 200 / 900 / 3,000 / 9,000 | instant / 5 min / 30 min / 2 h | New (merges with 11) |
| 21 | **Washer** (New) | Sponge, Mitt, Bubble Glove, Golden Glove (coins) | Scrub 15% faster a tier | 45 / 250 / 1,200 / 5,000 | instant / 5 min / 30 min / 2 h | New (builds on the Tools board) |
| 22 | **Counter** (New) | Wood, Painted, Marble, Gold Marble | +2%, +4%, +6%, +8% tips | 300 / 1,500 / 6,000 / 20,000 | 5 min / 30 min / 3 h / 12 h | New (13 is tier 3) |

## Decor (look and a small bonus, shown in a Decor tab)

| # | Build | What it is | Bonus | Cost | Time |
|---|---|---|---|---|---|
| 23 | **Potted Plants** | Three leafy pots by the windows | +1% tips | 150 | 2 min |
| 24 | **Bubble Wallpaper** | Pastel wallpaper with bubbles | +2% tips | 600 | 15 min |
| 25 | **Fish Tank** | A glowing tank on the wall | Waiting cats stay calm 10% longer | 800 | 8 h |
| 26 | **Chandelier** | A crystal chandelier | +3% tips; the spa sparkles | 7,500 | 4 h |
| 27 | **Rug Set** | Soft round rugs under the tubs | +1 star on the spa rating | 400 | 10 min |

Decor never changes what a cat pays by more than a few percent, so it stays a nice extra and never something a player has to buy.

## Build order (what to build first)
1. Turn on `builds`, `stations` and `toolsBoard` in dev, so rows 1 to 10 show at once.
2. Server: a general bonus system (tips %, patience %, rarity chance, step speed), each build's bonus kept in BuildRules and saved with the builds the save already keeps. One switch, `buildCatalogue`.
3. Rows 14, 15, 20, 22 and 23 to 27 first: they use bonuses that already exist (patience, tips, rarity, step speed).
4. Rows 16, 17 and 18 after: each adds something new (a step, a bench place, pet levels).
5. Model-Agent: a model or a placeholder for each new build, saved under `CleanACat_Build_<Name>`. Design-Agent: the card's short line, the Decor tab and the tier slot.

## Open questions for Derek
- Should decor be a separate tab, or mixed into one list?
- Is a 24 h build fine for the biggest ones, or cap it at 12 h?
- Any builds you want that aren't here?
