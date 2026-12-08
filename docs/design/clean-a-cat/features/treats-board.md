# Daily treats board in the world

Issue 1772. Spec: Design-Agent. Build: Gameplay-Engineer. Board model: Model-Agent. Switch `treatsBoard`, off by default (rule 16), needs `checkinCard`.

Derek's words (2026-12-04):
> the daily treats board from the game is an interested concept we could consider also to improve on it

## The call
The board sits beside the Check in card. It is the same seven day card, shown in the world. One set of rewards, one save, one server check (`CheckinService`). Nothing new is paid and nothing new is stored. Why: two daily rewards would double the free income and split a child's attention; one reward seen in two places is found more often.

## What the player sees
- A cork board in a wooden frame on the spa's inside wall beside the door, seven pinned cards in a row of four over a row of three, day 7 twice as wide.
- Each card is the day's reward picture and its count, the same pictures as the Check in card (`CheckinViewRules`), with the day's digit in a corner.
- Today's card is tilted, has the gold edge of `checkinToday` and bobs gently. Tomorrow's has the lilac edge, so the next reward is always teased.
- A taken day keeps its picture, dimmed, with a paw stamp over it.
- When today's reward is ready, a present floats over the board and can be seen from the counter. No sound loop, no arrow across the screen.
- Reduced Motion: no bob and no float, the gold edge stays.

## How it works
- Walking up to the board shows one prompt (a hand picture). A tap claims today's reward through the same remote the card's Claim uses. The reward flies from the pinned card to the wallet or the pets button.
- With nothing to claim, the tap opens the Check in card, so the week is readable close up.
- The board is drawn on each device from `CheckinDays` and `CheckinReady`, which the server already sets on the player. It only shows on the player's own spa.
- It never opens a window by itself and is not part of the first session: it appears when the Check in button does (3:45 of the first session).

## Better than the reference
- Clearer pictures: one picture and one count a card, no words.
- Tomorrow is marked, and day 7 is big from the first day.
- No streak. Days played count, not days in a row, so missing a day loses nothing (rule 10). The board never shows a broken chain, a timer or a "come back" line.

## Economy and retention answers
- Faucet: none added. The board pays exactly what the Check in card pays, once.
- Why come back: the next card is visible in the room every session.
- Pressure: none. No countdown and no loss.

## Model
`CleanACat_Prop_TreatsBoard`: frame about 6 studs wide and 4 tall, seven flat card parts named `Card1` to `Card7` with a front face for a SurfaceGui, a small `Stamp` part on each. Under 400 triangles. A wall spot named `TreatsBoardSpot` on each plot model.

## Tests
- The board shows the same seven rewards as the card for the same save and week.
- A claim at the board and a claim on the card cannot both pay the same day.
- With `treatsBoard` off nothing is placed.

Template: no.
