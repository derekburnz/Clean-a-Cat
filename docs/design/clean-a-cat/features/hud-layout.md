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

## The plan (third pass, after Derek's barber game references)
Takeaways from those pictures, with suggested follow-up issues: shared folder `work/2193-hud/barber-takeaways.md`.
- **Left quick menu, 2 by 3, pictures with no boxes and the word on the picture (5):** Shop, Build, Cats, Helpers
  (once one is hired), Claim.
- **Top right pills in Roblox's own row (3):** Quests, Daily, Settings (gear only).
- **Merged:** Claim holds the play gifts and the free cat (red ! when one waits, a ring filling to the next play
  gift). Daily holds the daily gift and the advent calendar. Quests gets CatPass as a tab. Settings gets Profile as a
  My stats tab. Cats gets Pets as a tab (Index rework 2189). Shop gets Supplies as a tab.
- **Removed:** the Map button and card; the More arrow and tray; the round play gifts present.
- **Stays:** coins and bells, the quest tracker, the starter pack ad on the right.
- 17 buttons become 8, with nothing behind an arrow.

## Knock-on work
- Map: close PR 2168 (map card faces and stall pins) and issues 2163, 2166 and 2125 (they fill the map card). The
  `townMap` switch goes off on dev; the town ring itself and its stations stay.
- New: the Claim card (play gifts and free cat) and the Daily window (check-in and advent), each claim still checked
  by its own server code; CatPass as a Quests tab, Profile as a Settings tab, Supplies as a Shop tab.
- Build behind one switch, off by default, with today's grid and tray kept as the rollback.

## As built (switch `hudQuick`)
- `UI/HUD/SideButtons.luau`: each button's `quick` place ("left", "top", "ad" or none), the Claim button (play gifts
  card), the pills in their own ScreenGui at `GuiService.TopbarInset`'s right end. Short screens put the five pictures
  3 across so they stay above the thumbstick.
- `UI/WindowTabs.luau`: picture tabs in an open window's title band, one line each in `UI/init.luau`. Cats: Index,
  Pets, Looks (the tabbed Index of 2189 keeps them). Shop: Supplies. Claim: the free cat while it waits. Daily: the
  advent calendar while it runs (`UI.setAdvent` marks the card). Quests: the CatPass and Trophies while `questPassAwards` is off, else its own Pass and Awards tabs (2215).
  Profile (2192) joins with `WindowTabs.add("Settings", "Profile", "Star", shown)` once its window exists.
- The Map button is simply not placed with `hudQuick` on; the town map card's work (PR 2168, issues 2163, 2166,
  2125) is for the coordinator to close, and `townMap` can go off on dev with the flags workflow.
