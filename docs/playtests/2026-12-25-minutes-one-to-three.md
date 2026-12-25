# Minutes one to three, as a new player on a phone sees them

Issue 4483. Derek, 2026-12-25: "continue working", then "check how the game is doing where funnels fall off possible issues and fix them". The first minute and the later quests have their own reports (`2026-12-25-new-player-start-live-118.md`, `2026-12-25-every-funnel.md`). This one follows a new player from the opening to the quest after the first paid wash, on the build the ads ran on (version 118, `90546232`), on a phone screen of 844 x 390.

## Answer

Nothing breaks and there is no long wait. Two moments send the player's eye to the wrong place, and both sit where the funnel loses people. After the kitten's wash the camera looks at an empty wall while the first customer stands behind it. After the first paid wash everything points at the next cat while the finished quest's Claim, which leads to Jo, waits with no pointer.

## Second by second

Played at a steady pace with a short think before each tap. A child who reads slowly takes longer.

| Time | What happens |
|---|---|
| 0:05 | The box and its tip. Opened at about 0:08 |
| 0:09 | "Pick him up", then "Take him to the tub" at 0:11 |
| 0:15 | The kitten is in the tub |
| 0:39 | The kitten's photo |
| 0:41 | "Open the spa!" is tapped. The camera goes back to the player facing the back wall and the closed off back door |
| 0:42 to 0:49 | Shop, Check in with a red "!", Build, Christmas Pass, Index and Pets arrive one every 1.2 seconds. An arrow at the screen's edge says the cat is behind |
| 1:28 | The first customer's recap: 300 coins on six pay rows |
| 1:30 | The quest card shows Claim. Two seconds later the finger says "Take the cat" |
| about 1:50 | A player who stands still gets Suds's "Build an upgrade" card beside that Claim |
| after Claim | "Hire Jo" shows at once with the arrow on Helpers. This part works well |

**No wait for the first customer.** They set off when the kitten is in the tub and need about 20 seconds, so at a normal pace the cat is on the counter before "Open the spa!" is tapped. A child who washes the kitten in under about 20 seconds waits for the rest of it.

## What costs players most, in order

The funnel says where players leave, not why. The reasons below are guesses until a switch is tried.

1. **The first Claim has no pointer.** The clearest drop is between the first paid wash and this Claim. Already built as `firstClaimArrow` (issue 4475), held for the numbers of December 26.
2. **The spa opens on an empty wall.** The door, the counter, the customer and their cat are all behind the camera, and the first thing asked is to turn round, on a phone, with a thumb. Built here as `openLook`.
3. **Suds's "Build an upgrade" card talks over that Claim.** It asks for something the player does not need yet. Built here as `cardAfterClaim`.
4. **Six buttons arrive while the player looks for the cat.** Each one moves and one has a red "!". Not built: with `openLook` on the cat is in the picture, so see first if this still matters.
5. **Nothing says what the 300 coins are for.** Jo shows only after the Claim. Not built: the arrow on the Claim answers it sooner than a new hint would.

## Words with no picture

The six pay rows on the first recap are words and numbers, and "Take the cat" and "Hire Jo" are read off the card. Each has an arrow, a finger or a face beside it, so a child who cannot read still gets through. "Main Quest" and "Quick Wash 15m left" mean nothing to them and nothing depends on them.

## A reason to stay after the first wash

There is one, Jo, and it is good: a helper who washes by herself. It sits behind the one tap nobody points at.

## What was built

Both are first session changes, on in dev so Derek can try them and off in live until he picks them. Nothing opens by itself.

- `openLook`: the camera's glide back from the kitten's wash ends facing the counter and the door. Only that once, never while the player has the controls. It stays in front of the wall behind it.
- `cardAfterClaim`: Suds's guide cards wait while the first quest shows its Claim. Later quests hold nothing.

## How it was checked, and what was not

The real server and client code ran together in the cloud with pictures of each moment. The pictures use a stand in player and flat light, and the time a child needs to scrub is set by the script. No live server was joined. The Claim's own tap did not work in the cloud copy, so it was sent as the button sends it; players on live do claim. In the last runs the cat on the counter had no place in the cloud copy, so the edge arrow is missing from the side by side pictures. The look, the turn on a real phone and the feel of the glide need one go on the dev copy before `openLook` goes on.
