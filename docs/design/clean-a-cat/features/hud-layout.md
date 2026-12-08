# HUD layout: a small quick menu, claims on top, no More tray (issue 2193)

Derek, 2026-12-08: "fit most of the UI on the screen without having to have a drop-down menu". After the first three
options (two rows across the screen, a top bar plus grid, big bottom buttons): "all of them seem way too cluttered ...
just like a quick menu on the left ... merge together into one button, especially the things like gifts ... smaller
buttons on the top of the screen, just for claiming things that don't really need to be done often", and "remove
things like maps that don't really need to be in the game". Mock: `assets/clean-a-cat/ui/screens/hud-layout.html`
(`?state=quick|gifts`, `&touch=1` for a phone). Pictures: shared folder `work/2193-hud/hud-plan.png`.

## Button count (main, 2026-12-08)
Today (`hudTidy`, `moreArrow`, `settingsMain` on dev): a grid of Shop, Build, Helpers, Settings and the More arrow;
in the tray Map, Quests, Gifts (check-in), Pets, Index, Supplies, CatPass; outside it the play gifts present (on the
thumbstick on a small phone), the starter pack ad and the Winter Bells chip. Coming: Profile (2192) and the advent
calendar (2178), and the free cat stand (2175) also has something to claim. That is 17 buttons, 7 of them hidden.

## What other games do
- Popular simulators keep a short column of big buttons on the left for what a player does all session (shop,
  inventory or pets, upgrades), and push everything occasional into small round icons in Roblox's own top row: gifts,
  rewards, pass, codes, settings (Derek's ref-01 and `work/2193-hud/derek-topbar-ref.png`). Many build that row with
  the open source TopbarPlus module, which puts icons beside Roblox's own
  ([TopbarPlus](https://devforum.roblox.com/t/topbarplus-v331-construct-topbar-icons-with-ease-customise-them-with-themes-dropdowns-captions-labels-and-more/1017485)).
- Claims are merged: one gift or reward icon with a red dot opens a card with every daily, timed and event reward.
- Roblox's own guidance: group by job in a few edge zones and keep the thumbstick and jump corners clear on touch
  ([UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design)).

## The plan
- **Left quick menu (4, words on the picture):** Shop, Build, Cats, Helpers (Helpers once one is hired, as today).
- **Top row, small round icons with no words (5):** Gifts, CatPass, Quests, Profile, Settings. Same row and size as
  Roblox's own buttons (44 px), right of them. Gifts has the red dot when anything waits and a green ring that fills
  toward the next play gift.
- **Merged:** the daily gift (check-in), play gifts, advent calendar, free cat and CatPass rewards into one Gifts card
  (a picture card each, green Claim when ready, the time left when not). Pets into Cats (the Index rework, 2189, already
  makes Cats, Pets and Cosmetics tabs). Supplies into the Shop as a tab.
- **Removed:** the Map button and card (the town is one ring a player walks and sees); the More arrow and tray
  (nothing is hidden now); the round play gifts present (its ring moves onto the Gifts icon).
- **Stays:** coins and bells, the quest tracker, the starter pack ad on the right.
- 17 buttons become 9, with nothing behind an arrow.

## Knock-on work
- Map: close PR 2168 (map card faces and stall pins) and issues 2163, 2166 and 2125 (they fill the map card). The
  `townMap` switch goes off on dev; the town ring itself and its stations stay.
- New: the Gifts card (one window reading the existing check-in, play gifts, advent, free cat and CatPass
  controllers; each claim still goes to its own server check). Supplies tab in the Shop.
- Build behind one switch, off by default, with today's grid and tray kept as the rollback.
