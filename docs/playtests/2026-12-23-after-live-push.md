# Check after the live push, 2026-12-23

Issue 4102 (also covers 4029). Asked by Derek: make sure Studio, dev and live are on the same version, test PC, phone and controller, and walk through everything changed in the last 24 hours.

Build tested: a local scratch copy built from main `473e8c9e`, with the same switches live has on. Nothing saved, published or bought. No live server joined.

Sizes: PC 1502x908, phone iPhone 14 in the Studio device simulator (844x390), gamepad through the Studio Controller Emulator at PC size. The simulator is not a real phone or pad; Derek's own device run is the last word.

## Summary

- Versions match. Live, dev and the Studio test copy all run the same game files.
- Gameplay works on PC, phone and controller: opening, wash, photo, recap, open the spa, build, finish, pets, shop, helpers.
- 36 of the fixes from the last 24 hours were seen working. None was seen broken.
- Two new bugs, both about looks: Supplies price text is unreadable when you can afford it (PC), and on phone the Teleport Spa button sits on top of the new helper card.
- A few fixes could not be checked in a local copy (list below).

## 1. Do the versions match

| Place | Built from | Proof |
|---|---|---|
| Live | `473e8c9e` | publish run 51395288727, 12:33 PM ET, place version 110 |
| Dev | `1538ccfc` | publish run 51274916637, place version 1164. Later merges were documents only, so no new publish |
| Studio test copy | `473e8c9e` | local Rojo build |

- `git diff` of `games` and `assets` between `1538ccfc` and `473e8c9e` shows one file, a test fixture that is not part of the place. So the game content is the same in all three.
- The live publish of `473e8c9e` came back as version 110, the same number as the push of `b74545dd` earlier in the day: the built file did not change.
- Full check passed on `473e8c9e`.
- Switches: 1148. Dev and live differ in three, all dev only on purpose: `starterAlways`, `ownerTest`, `figureWatch` (flags run 51396968525).
- The Studio switch store had `helperRow` and `openingReplay` on where dev has them off. Set both to false (flags run 51388116996) so Studio playtests of the dev copy read what dev reads.

## 2. Gameplay per device

| Step | PC | Phone | Controller |
|---|---|---|---|
| Opening: box, pick up cat, walk to tub | works | works | works |
| Wash: scrub, foam, brush | works | works | works (L stick moves, R2 holds) |
| Bow and photo | works | works | photo works; bow step not reached on this cat |
| Recap and Open the spa | works | works | works |
| HUD and menus open | works | works | works (Menu key, then D-pad) |
| Build, wait, finish | works | works (touch scroll) | works |
| Pets, fuse | works | works (Fuse all) | not run |
| Helpers hire and level up | works | works | not run |
| Teleport Spa from town | works | works | not run |

Console: clean, apart from the local no DataStore warnings and `ContentId rbxassetid://203785492 ... Asset type does not match requested type` three times.

Pictures: [two builds at once](captures/after-live-push-2026-12-23/pc-two-builds.jpg), [pad wash](captures/after-live-push-2026-12-23/pad-wash.jpg), [pad build, Press to finish](captures/after-live-push-2026-12-23/pad-build-press-to-finish.jpg).

## 3. Walk through of the last 24 hours

### Seen working

| Issue or PR | What | Seen on |
|---|---|---|
| 4027 | wash music | PC |
| 4057 | camera stays put on scrub, foam, brush, bow and photo clicks | PC |
| 4055 | cat turns after the front is scrubbed | PC |
| 4035 | HUD ready | PC |
| 4041 | goal card snug | PC, phone |
| 4059 | build now | PC |
| 4058 | any two builds with the second builder pass, refused without it | PC |
| 4061 | two builder copies | PC |
| 4048 | one builder copy, real builder hidden | PC |
| 4032 | Cat Hotel buildable at Level 2 before Third Tub | PC |
| 3992 | finish scenes: hotel door, hotel room, Hand Jug | PC |
| 3986 | Third Tub scene shows three tubs | PC |
| 3977 | finish scenes clear: Counter, Chairs, Counter 2, Plants, Spa Level 2 and 3 | PC, phone |
| 3995 | wallpaper goes on and the camera shows it (plain walls) | phone |
| 4063, 4089 | pet stacks, crate beside | PC, phone |
| 3991 | pet slots fill | phone |
| 4047 | pet rows | PC |
| 3993 | fuse cheer, single and Fuse all | PC, phone |
| 3965 | looks owned and bare | PC |
| 4039 | open room | PC, phone |
| 4046 | Index with no goals, plain bar | PC |
| 4040 | tools prices, maxed row stays | PC |
| 3983 | gaps tidy in Supplies and Spa decor | PC |
| 4045 | red prices when short (but see bug 1) | PC |
| 3974, 4018 | four packs in the build | PC |
| 4044 | Advent calm | PC, pad |
| 4036 | level up snappy (0.11 s PC, 0.10 s phone) | PC, phone |
| 3988 | one clear arrow at the counter | PC |
| 3978 | wash screen tidy, Give up clear of the tub | PC |
| 4026 | New! stamp on the recap, no extra card | PC |
| 4043 | Teleport Spa button hides with Shop open and teleports (but see bug 2) | PC, phone |
| 4062 | giant crate and FREE PET! sign | PC |
| 3975 | names off the HUD | PC, phone |
| 4084 | finish wording per device: Click, Tap, Press | PC, phone, pad |
| 4064 | menus still fine after about an hour (loose check) | PC |
| 4042, 4056 | in game event toast | PC |

### Could not check in a local copy

- 4025 goal funnel: analytics only.
- 4038 join fast: needs a returning save.
- 4033 mud sure and crate goal: the test save never got past Goal 1.
- 3985, 3990: gate only, covered by the full check pass on `473e8c9e`.
- 3983 on the Profile card: the Profile button is hidden at this stage.
- 3978 Dry picture: no dry step, the Dryer is hidden.
- 3988 with the Starter tile showing.
- 4042, 4056 push notification.
- 4062 the board face.

## 4. Bugs

### 1. Supplies price text is unreadable when you can afford it

- Severity: Medium
- What happened: On the yellow buy buttons the amount and the price are dark blobs. The text is dark with a stroke of the same colour (`TextInkPlug`) that fills the digits.
- Should: Amount and price read clearly, like the red short-of-coins state does.
- Size: PC 1502x908
- Steps: Have enough coins, open Build, tab Supplies.
- Area: ui
- Console error: none
- Cause (guess): the change for red short prices (PR 4045). Path `HUD.Root.Supplies.Holder.Card.Stack.Body.<item>.Buy.Amount`.
- Issue: 4109
- Picture: [pc-supplies-price-text.jpg](captures/after-live-push-2026-12-23/pc-supplies-price-text.jpg)

### 2. Phone: Teleport Spa button covers the new helper card

- Severity: Medium
- What happened: In town the Teleport Spa button sits on top of the "A new helper, hooray!" card. It hides the card's text and part of its Sure! button.
- Should: The button hides or moves while a card shows in that spot.
- Size: Phone iPhone 14 844x390
- Steps: Go to town on a phone when the new helper card pops up.
- Area: ui
- Console error: none
- Cause (guess): `PlayerGui.HomeBar.HomeSpa` does not know about `HUD.Root.SudsBubble`. The hide rule from 4043 covers windows, not this card.
- Issue: 4110
- Picture: [phone-teleport-spa-over-card.jpg](captures/after-live-push-2026-12-23/phone-teleport-spa-over-card.jpg)

## 5. Small things, no issue filed

- The "Take the cat" hint and arrow show during build finish scenes.
- On Second Tub the builder once stood between the camera and the tub.
- Build says "Next: Waiting Chairs" while the chairs wait for a finish press.
- The Helpers window rewrites one helper row's text again and again.
- The first HUD click after a state change is sometimes ignored on PC.
- The "Tomorrow" card popped up by itself over the wallpaper finish scene on phone.
- Phone HUD buttons are 45x45.
- Controller: D-pad right from Shop jumps to the top right pills and back (Shop, Check in, Build, Cat Pass, Index). It works but the order is odd.
