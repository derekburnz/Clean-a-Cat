# Street board: what's new and thank you for the ideas

Issue 1767 (with 1809). Spec: Design-Agent. Build: Gameplay-Engineer. Model: `CleanACat_Prop_IdeasBoard` (Model-Agent, on main; its part `Screen` takes the SurfaceGui). Switches, off by default (rule 16): `streetBoard`, `boardNames` (player names, off at launch) and `boardNext` for the next update line (after launch only).

Derek's words (2026-12-04):
> can also add a thank you for ideas/update board outside the spa's in the streets

## Where
One board on the street beside the spawn, facing the path to the spas, so every player passes it. One for the whole server.

## What it shows
Readable from 20 studs on a phone, so few and big things.

- Top half, "What's new": the last three updates. Each is one picture, a short name (three words at most) and a date as digits. Newest first, the newest with a "New" tag for 7 days.
- Bottom half, "Thank you": up to six ideas from players that shipped. Each is one picture and a short name. With `boardNames` off (the default) no player name is shown; the heading thanks everyone.
- With `boardNext` on, one line between the halves: a calendar picture, "New on Sat" and one small sneak peek picture. No countdown and no "hurry". It hides when the date has passed.
- Walking up and tapping the hand prompt opens the same content as a window with the older entries, twelve at most.

## Player names
- Off at launch. A name is shown only when the player said yes in the feedback window to "Show my name on the board", and then as the Roblox display name read live from the user id by the server.
- Names and user ids are never in the repo or in a workflow's output (rule 13). The board entry keeps the user id in the DataStore only.
- A player can take the yes back in Settings; the name goes at the next read.

## Data
- A DataStore entry `Board_v1` holds the lists. A workflow `tools/opencloud/board.sh add-news|add-idea|remove|show` writes it, dev by default, live only with the owner's go-ahead like the other live tools.
- An entry's picture is a key of `Icons.IMAGES`, never a raw asset id, so nothing unreviewed can be shown. Text is our own, written by the team, at most 24 letters.
- The server reads the entry when it starts and each 10 minutes and sends it to devices in one remote; devices draw the screen.
- Empty lists: "What's new" shows the game's logo and the bottom half hides.

## Economy and retention answers
- No currency in or out.
- Why come back: a player sees that the game changes each week and that ideas are heard. It pairs with the feedback window (`feedback`).
- Pressure: none.

## Tests
- More than three news entries show the newest three; the window shows twelve.
- An entry with an unknown picture key is skipped.
- With `boardNames` off no name is sent to any device.

Template: yes.
