---
name: hud-layout
description: Derek's HUD layout calls (top row, one way in, icons). Read before any HUD or menu button work.
---

Derek, 2026-12-10 (issue 2713, switch hudDeclutter):
- One way into each screen. Never two menus that lead to the same window (e.g. the Index).
- Top right round row: small dark circles (Roblox top bar look), one picture each, no words. Kept: Quests, CatPass, Daily, Pets, and the Settings gear LAST at the top right "as most games do".
- No Plus perks button ("not needed"). Looks (bow) is a tab of Pets, not its own icon. Trophies live in Quests > Awards.
- Friend bonus: small dark icon, no "+%" words.
- Bells are not in the coin pill: a small gentle side pop every couple of gains; total in the Event Booth window.
- Choices in Settings: dropdowns with text options, not little boxes (another thread, 2026-12-10).
- References he likes: shared folder references/town-circle-2026-12-08/ref-01.png (top bar row), references/cat-cafe-2026-12-08/.
- Roblox's own top left buttons (menu, chat) follow the player's own Roblox theme; no game setting found to make them dark (checked 2026-12-10).
- Upgrade and Friends pictures to be redrawn: issue 2718 (model).
- Derek 2026-12-16 (issue 3290): Invite friends goes in the top bar row with "a simple 2 person outline like most roblox games use" (switch inviteTop: first in the row, outline drawn in code in HUD/Icons, no upload; the friends circle beside the coins goes, a thread's pick). Pets leaves the top row and is the sixth button of the left quick menu after Helpers, and the Cats button there reads "Index" (both switch petsLeft). So the row is now Invite, Quests, CatPass, Daily, gear. Pictures: shared folder work/3290-invite-top-pets-left/. Gate traps: dev state pins a dev switch on, so a "before" scene must skip its checks there; a button's AbsoluteSize is tiny mid arrive motion; the gate's SVG does not draw ClipsDescendants as Roblox does.
- Derek 2026-12-17 (issue 3529, switch rewardsOne, PR 3538): Play gifts, Daily and Advent are one Rewards window from a present at Quests' old row place; Quests moves to the left menu at Claim's place; red "!" when any reward is ready. Row: Invite, Rewards, CatPass, gear. Details: rewards-one.md.
- Starter Pack ad (Derek 2026-12-15 phone test: "too in the middle of screen"; same complaint as 2026-12-03, when hudCompact moved it to the top row left of the coins, which is still the middle on a phone). Issue 3207, PR 3220, switch starterTile: on a short screen it is the last quick menu button on the left (Midas, "Starter", opens the window); tablets and console keep the ad at the right under the goal card. Not covered: coinOffer's ad on a phone (held switch). Trap: a full local gate run of 4 sizes took 56 min, and prepush --full got cut off by a machine restart; run the 4 short dev sizes alone with nohup.
- Waiting cats (issue 3194, 2026-12-15, a thread's pick, not yet Derek's call): Derek took the cat bubbles off the HUD on 2026-11-26 (issue 738), so they must not come back as HUD faces. With hudTidy on, Who's next? has no way in. Pick: faces in a pill beside Next cat on the recap (build issue 3195, switch recapPick). Pictures: shared folder work/3194-waiting-cats/.
- Left menu vs thumbstick (issues 3240, 3241, PR 3245, 2026-12-16, a thread's picks, not yet Derek's call). thumbClear: only the A06 size (705 x 338) cannot hold two lines above the zone (78 px of room, two 45 px lines); there the menu is one line, or when that would reach the coins (seven buttons, Large HUD, a price word like "10 Robux") the low line starts right of the zone (x 208). coinOfferTile: on a short screen the coin offer is the existing CoinBoost quick button beside Shop (tap opens the Shop on the pass), the card hides; needs coinOffer, coinBoostButton, hudQuick. Trap: a gate scene that calls SideButtons.setLook must put the look back in close, or later scenes draw the changed button.
