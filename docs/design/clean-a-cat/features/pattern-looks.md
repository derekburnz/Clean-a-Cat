# Pattern looks and sign skins (switch patternLooks, issue 2997)

Derek, 2026-12-12: "add more wallpapers/sign skins like the bubble one where its not just a solid color can also look at catch a cat cafe repos decor for ideas".

## What the player sees
- Looks > Spa decor lists four new wall looks after the others. A locked one shows its picture under the lock, the coin and its price. A tap buys it (coins come off once) and puts it on at once.
- An owned one works like every wall look: a tap puts it on, a tap on the worn one takes it off. One look covers every wall, so nothing mismatches (wall-looks.md).
- Inside: the walls take the look's pale paper and its pattern, built like the Bubble wallpaper's bubbles: whole on a wall, never over a door, window, wainscot, shelf or wall art, nothing floating or overlapping.
- Outside: the walls and trim take the look's colours, as every wall look does (outsideLooks).
- Sign skin: the spa's name signs (the window sign and the gate sign on the town ring) show the look's pattern round a cream name plate. The Bubble wallpaper gets its own bubble sign skin the same way. Solid colour looks keep the plain sign.

## The looks
| Look | Price | Inside | Sign rim |
|---|---|---|---|
| Candy stripes | 1,000 coins | upright pink stripes on pale pink | pink stripes |
| Picnic plaid | 1,500 coins | sage bands across, deeper upright bands, on pale mint | plaid |
| Diamond wallpaper | 2,500 coins | lilac and butter diamonds in staggered rows, on pale lilac | diamonds |
| Paw print wallpaper | 4,000 coins | pink paw prints, every other one turned a little, on warm cream | paws |

Six more (switch moreWalls, issue 5199). Derek, 2026-12-29: "make more wall paper options". Each has a wall colour of its own, so the room reads as a different spa from the door.

| Look | Price | Inside | Sign rim |
|---|---|---|---|
| Heart wallpaper | 1,500 coins | red and pink hearts on pink | hearts |
| Cloud wallpaper | 2,000 coins | white clouds on sky blue | clouds |
| Daisy wallpaper | 2,000 coins | white daisies on butter yellow | daisies |
| Grape checkers | 3,000 coins | big purple and cream squares | checks |
| Fish wallpaper | 5,000 coins | orange and yellow fish on teal | fish |
| Rainbow stripes | 6,000 coins | six colours of upright stripes on cream | rainbow stripes |

Each comes with a roof of its own (garlands with hearts, clouds and suns, daisies, checkered blocks, fish or rainbow lanterns), worn apart from the walls (switch roofSplit). With moreWalls off the six are not listed or sold; one a player bought stays theirs to wear.

Ideas from Catch a Cat Cafe's wall styles (cream, picnic and market stripes, the harlequin and paw signs); every pattern here is our own.

## Rules
- Looks only: no perk, no luck chip, not counted by the collection bonus. Nothing random, so no odds. Coins only, no Robux.
- Server decides: the client sends a look id; the server checks the switch, the id, not owned yet and the coins, then takes the coins and keeps the look. Owned looks are letters in the save's `catPass.wear` (key `patOwn`), like the sign trims' `signOff`: no new save field, no migration; an older server keeps the letters.
- Nothing opens by itself. With the switch off the looks are not listed, a bought one stays bought but is not shown, and signs are plain.
- Part budget: each pattern stays near the Bubble wallpaper's count on the walk-in plot (a few hundred thin, non-colliding, no-shadow parts), only while worn.

## Later
- The roof takes the wall look's colour too (issue 2998, switch roofLooks), for the page video reshoot.
- More patterns are one line each in `PatternLookRules.LOOKS`, `SIGNS`, a paper in `ThemeInsideRules.INSIDE`, a palette and a pattern function.

Template: no
