# Waiting cats beside Next cat  (2026-12-15, design thread, status: built, PR 3199, switch recapPick)

Issue 3194 (research), built by issue 3195 (PR 3199). Switch **`recapPick`**, off by default. Needs `customerCarry`, `nextCatCarry`, `queuePick`, `counterLine` and `recapControls` (the list the code reads is `RecapPickRules.NEEDS`). Not `recapSide`, which this note first named: dev holds that switch off and shows the middle card on every screen, so the pill stands beside whichever full card shows, and `recapControls` hides the phone's jump button where the pill sits. Mockup: `assets/clean-a-cat/ui/screens/waiting-cats.html` (states `recap`, `counter`, `row`; `node check.mjs --screen waiting-cats` passes at all seven sizes).

**Hook (one sentence):** after every wash the child sees who is waiting and picks the next cat with one tap.

## What is wrong today
- The tidy HUD (`hudTidy`, issue 738, Derek 2026-11-26: "the three cat bubbles are not needed") hides the waiting faces in `UI/HUD/Waiting.luau`. Those faces were the only caller of `UI.open("Queue")`, so on dev **Who's next? has no way in at all**, and `menuOnly` also takes the Wash next prompts off the customers.
- The pick still works in the world: the player can take any cat from its place on the counter (`RequestTakeCat(place)`), and each cat wears its face and gem (`rarityMark`). But Next cat on the recap (`nextCatCarry`) walks the child to the front cat by itself, so in the real loop nobody chooses. The hook in the GDD ("you pick who is next") is skipped every wash.

## Three options
| | Option | For | Against | HUD calls (2026-12-10) |
|---|---|---|---|---|
| 1 | **Pick on the recap** (state `recap`): the waiting cats stand in one pill beside Next cat. Next cat takes the front cat as today; a tap on a face takes that cat. | Seen after every wash, at the moment the choice is made. One tap. No new HUD piece, no window. The server already takes any place. | Adds up to three pressable faces beside the recap card. | Pass: nothing on the HUD, no new screen, no second way into any screen. |
| 2 | **Tap a face at the counter** (state `counter`): the face tags over the counter cats become pressable and open Who's next?. | No HUD change. Gives Who's next? one way in. | Only seen at the counter, and the Next cat walk goes past it. Small targets when four to six cats stand close (the tag already shrinks to its gem then). A face and its cat's Take prompt sit a thumb apart. Two taps and a window to do what Take does in one. | Pass. |
| 3 | **Slim dark face row** under the coins (state `row`), only while two or more wait; a tap opens Who's next?. | Always in view. | Brings back the cat bubbles Derek took off the HUD, and adds two to five HUD buttons. | Fails "fewer buttons"; against issue 738. |

## The pick: option 1
It is the only option that puts the waiting cats, and the level 4 pictures, in front of the child every wash, and it makes the pick part of the loop in place of a screen to go and find. It adds nothing to the HUD.

### Spec
- **Where.** A cream pill with the ink edge, outside the recap card, at the card's right, its bottom level with the Next cat button. The card and the Next cat button keep their size and spot (the `recapCalm` steady spot must not move by one pixel with the pill on or off).
- **What.** One round face per waiting cat behind the front one, front first, at most three. The face is the `RarityTag` look made pressable: the cat's portrait at its own dirt level (so level 4 shows the caked picture from PR 3175), a ring in the rarity's colour, the rarity's gem at the lower right. A cat not yet in the Cat Index wears the small star at the upper left. Pictures only on the faces.
- **Words.** One short outlined line over the pill, "Or pick!" (kids rule: short text with pictures is allowed; the faces work without it).
- **Sizes.** Faces 66 design px (49 real px on a phone at scale 0.75), never under 44 real px; 16 design px between faces. Mockup measured at 844 x 390 and 705 x 338: no overlap with the card, the coins or the top row, and the clean cat stays in view.
- **Small phones (issue 3202).** Where the room beside the card holds no full face or fewer than wait (667 x 375 showed none, 705 x 338 one), the pill is drawn tight: faces 60 design px (45 real px), 12 between them, in a column under or past the card's X. 667 x 375 then shows two faces and 705 x 338 three. Numbers in `RecapPickRules.TIGHT`.
- **Tap.** A face does what Next cat does, for that cat's place: the recap closes and the `nextCatCarry` walk goes to that place and asks the same `RequestTakeCat(place)`. No new remote and no server change; the server's own checks decide. Next cat and the X act as today.
- **When it shows.** Only on a customer's recap, with two or more cats waiting, and only for places the client already knows are pickable (`QueueViewRules.canPick`: a customer already served, so a new save's first cats stay as they are). A place whose cat is not yet out of its crate is left out. With nothing to pick there is no pill and no gap.
- **Gamepad and keys.** Next cat keeps the first focus. The faces are selectable to its right.
- **Motion.** The pill comes in with the card. No pulse or bob. A press scales the face (Reduced Motion: none).
- **Who's next? window.** Left as it is, with no way in while `hudTidy` is on. Removing it or its cards is a later clean-up, not part of this build.
- **Measure.** Share of washes started from a face against Next cat (one funnel step, added by the build issue if `cleanFunnels` has room).

### Not in this build
The counter tags stay as they are (not pressable). No pay or step count on the faces: the gem already says which cat pays more, and numbers would crowd the recap.
