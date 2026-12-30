# A face and a gem over each waiting cat  (2026-12-06, Design-Agent, status: agreed, not built)

Issue 1724. Switch **`rarityMark`**, off by default. Needs `counterLine` and `counterCards`. Numbers are in `tuning.md` section 21b.

Derek, 2026-12-04: "make something so its easier to differentiate between cats waiting on the" (cut off; "counter" is the coordinator's reading) and "also be able to differntiate between rarity of cats should be obvious also".

**Hook (one sentence):** one look at the counter tells a child which cat is which and which one is the rare one.

**Core loop**
- Every pick (about once a minute): the player looks along the counter, sees each cat's face and gem, and takes the one they want.
- Every session: a Rare or better cat's gem pulses once as it arrives, so a good cat is noticed without a pop-up.
- Every week: the six gem shapes become a code the player knows; the same shapes can later sit beside the same colours in the Cat Index and the crate's chance list.

**The tag (pictures only, no words, not pressable)**

Each cat on the counter already has a slim heart bar over it (`counterCards` with `counterSlim`, UI/CounterCard). The tag is added to that same card, centred above the bar, so there is still one card per cat and nothing new on the server.

| Part | What it is | Size on screen |
|---|---|---|
| Face | The cat's round portrait at its own dirt level (`Portraits` `<Name>_Dirty<level>`, the picture "Who's next?" uses), so muddy cats that look alike in 3D read as different cats. A 3 px ring in the rarity's colour, ink edge outside it. | 40 px, never under 36. This is under the 48 px that `Portraits` asks for elsewhere, on purpose: here the face only has to tell one cat from the next, and a wider tag is what collided before (`counterSlim`) |
| Gem | A round badge on the face's lower right corner: the rarity's colour from `Kit.RARITY`, a white shape inside, a 2 px ink edge. Special keeps its gold rim (`Kit.RARITY_RIM`). | 28 px, never under 24 |

| Rarity | Colour (`Kit.RARITY`) | Shape in the gem | Picture |
|---|---|---|---|
| Common | grey `8E97B2` | dot | drawn in code |
| Uncommon | green `5FC98B` | leaf | new, Model-Agent (image gate); a rounded square drawn in code until it lands |
| Rare | blue `5FA8FF` | diamond | drawn in code (a square turned 45 degrees) |
| Epic | purple `C07CFF` | star | Icons `Star` |
| Legendary | gold `FFC94D` | crown | Icons `Crown` |
| Special visitor | ruby `E62E5C`, gold rim (lilac `8F62F0` until 2026-12-29, too close to Epic: switch `specialRuby`, issue 5219) | sparkle | Icons `Sparkle` |

Shape and colour both say the rarity, so a child who cannot tell the colours apart still can. The shapes are plain and our own; nothing is taken from another game.

**Where and when**
- Above the heart bar, which sits 2.1 studs over the cat (`SLIM_UP`). The whole tag is about 50 px wide, narrower than the gap between two counter places on a 667 by 375 phone; every second place's tag rides up with its bar (`SLIM_LIFT`), so neighbours never overlap.
- It never covers the Take prompt on the cat, the heart bar or a customer's head. If it would, it moves up, never down.
- Hidden further than 32 studs off (`CounterCardRules.FAR`), during a wash (`washScreen`), and for a cat being carried or in a tub.
- A Rare, Epic, Legendary or Special cat's gem pulses once when the cat is set on the counter: up to 1.15 times and back in 0.3 s. No sound, no pop-up, no loop. With Reduced Motion there is no pulse.

**Data:** all on the device already. The cat's kind gives its rarity (`CatRules.rarityOf`) and its dirt level picks the portrait. No remote, no server part, no save change. Pictures are preloaded with the other portraits.

**Odds rules.** The tag shows what a cat already is. It is not a purchase, a roll or a promise, so there is no percent, no "lucky" and no chance wording on it. The colours are exactly the ones the chance lists use, so a colour means the same thing everywhere. How often each rarity visits stays where it is shown today (the chance board, the Cat Index and "Who's next?"), as percents that add to 100, never on the tag. Nothing is sold to keep or reach a rare cat (gdd.md, Monetization).

**Build scope**

| System | Smallest version | Size | Owner |
|---|---|---|---|
| Pure rules (`RarityMarkRules`, with specs) | Shape and colour by rarity, portrait name by kind and dirt level, sizes and floors, who pulses | S | Gameplay-Engineer |
| The tag on UI/CounterCard | Face and gem above the slim bar for counter cats, hide rules, one pulse | S | Gameplay-Engineer |
| Leaf picture | One white leaf on clear, 128 px, through the image gate | S | Model-Agent |
| Later, own switch | The same gems beside rarity in the Index, the crate's chance rows and "Who's next?"; cats still in a carrier in the line | S each | Design-Agent |

**Risks**
- Tags crowd the counter on a small phone. Mitigation: 50 px wide against the 84 px card that collided, the stagger the bars already use, and Sync-Agent's four device captures before it is signed off.
- The face gives away the coat before the wash. Mitigation: it is the dirty portrait, the same one the bench card already shows.
- Grey Common gems look "bad". Mitigation: every cat gets a gem and a face of the same size; only Rare and better pulse.

**Out of scope for now:** names or words on the tag, pay or steps on the tag (the bench card has them), a tag on other players' counters seen from the street beyond 32 studs, sorting the counter by rarity, any sound.

**Open questions for the owner**
1. Did the cut-off note mean the counter? Recommended: yes; the counter is where the player picks.
2. A leaf for Uncommon, or stay with plain shapes only? Recommended: the leaf, since a square and a diamond are close for a small child.

**Decision line:** `2026-12-06: Each cat on the counter wears its dirty portrait and a gem whose colour and shape give its rarity (switch rarityMark, issue 1724). Why: Derek could not tell waiting cats apart or see their rarity; pictures read for children who cannot read or tell colours apart.`
