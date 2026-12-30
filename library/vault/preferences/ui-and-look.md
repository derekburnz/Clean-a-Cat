---
name: ui-and-look
description: Derek's calls on the HUD, icons, buttons, colours and text. Read before any UI or look work.
tags: [vault, preferences, ui]
areas: [ui, vfx, animation]
match: ["hud", "icon", "button", "colour", "color", "font", "text size", "toast", "outline", "tooltip", "dropdown", "emoji"]
---
# UI and look

One call per line, with its date. His exact words: [history](../history/ui-and-look.md). Open that only to settle what a line means.

Windows and menus have their own page: [menus-and-windows](menus-and-windows.md). Marks, bubbles and prompts in the world: [world-and-town](world-and-town.md).

## Always
- **Pictures first, for little kids:** every UI, reward and action works from pictures alone, with short clear text beside them (not no text). (2026-12-03, clarified 2026-12-09) Check: [text-only-for-kids](../recurring/text-only-for-kids.md)
- **Calm screens:** no menu opens by itself, no pop-ups over play, detail behind a tap. Only exception: the notification opt-in ask, never in the first 3 minutes of a visit. (2026-12-08, again 2026-12-25, issue 4577, switch `askAfter3`) Check: [menu-opens-by-itself](../recurring/menu-opens-by-itself.md)
- **No pop-up for a filled CatPass level:** the red "!" on the CatPass button says a reward waits. (2026-12-22, issue 3906, switch `passQuiet`)
- **No "Quest done" pop-up.** A finished daily or weekly quest pays quietly; the coins go up and the Quests window shows it done. (2026-12-25, issue 4635, switch `questQuiet`)
- **No pop-up for a new Index stamp** (a new cat, a special visitor's cat, a Resident, a hidden mark): the New! chip on the wash result and the New! tag in the Index say it. (2026-12-22, issue 4022, switch `stampQuiet`)
- **One prize pop-up per claim:** a claimed crate shows once, not again as "You got a crate!". (2026-12-23, issue 4137, switch `cratePopOnce`; every giver of a crate, issue 4364, `crateOneLine`)
- **No empty colour block on a notice bubble:** with no picture it is only its words, centred. (2026-12-22, issue 3936, switch `toastPlain`)
- **Phones first:** landscape lock, no cutscene black bars, nothing cut off or overlapping at the smallest phone. He tests on a phone. (2026-12-08) Check: [phone-overlap-and-clipping](../recurring/phone-overlap-and-clipping.md)
- **Look rule:** every UI or look issue names its look skills (`ui-review`, `roblox-gui`, `roblox-ui-genre-studs`, the Blender package for icons and portraits) and the thread uses them. (2026-12-09)
- **A random reward opens with a show and says plainly what you got:** an opening animation, then each item big with its picture, name, what kind of thing it is, its rarity and whether it is new or a duplicate, and a summary for a multi roll. (2026-12-19, Snow Globe, issue 3588, switch `globeOpen`)
- **Copy what worked in Catch a Cat Cafe** (his own game): designs, UI, text outline, leaderboards. (2026-12-08)

## HUD
- Fewer buttons, related menus grouped, exactly one way into each screen. No Plus perks button. (2026-12-09) Check: [hud-clutter](../recurring/hud-clutter.md)
- **Top row:** small dark circles in the plain standard Roblox top bar style, one picture each, no words. Order: Invite (a simple two person outline, like most Roblox games use), Quests, CatPass, Daily, and the Settings gear last. (2026-12-10, 2026-12-16)
- **One Rewards button:** Play gifts, Daily gifts and the Advent calendar are one window with tabs, opened from one round present in the top row where Quests stood; Quests moves to the left quick menu where the timed reward button (Claim) was. Red "!" marks on the button and its tabs show a reward is ready. (2026-12-17, issue 3529, switch `rewardsOne`)
- **A new event says so:** a quick banner at the top middle when a day event starts, gone by itself, no taps needed. (2026-12-22, issue 3948, switch `dayStart`)
- **Left quick menu:** Shop, Build, Cats, Helpers, Claim, then Pets as the sixth. Looks is a tab of Pets. (2026-12-08, 2026-12-16)
- Nothing sits in the middle of the screen: ads and offers go to a side or the quick menu. (2026-12-03, said again 2026-12-15)
- **Phone menu:** the left quick menu is a tidy grid of menus only; the 2x money button (since 2026-12-24 beside the coins, below) and the Starter Pack are offer tiles on the right under the goal card, and the 2x money picture reads as "x2" at a glance. (2026-12-21, issue 3834, switch `phoneMenu`; placement and picture are a thread's picks)
- **The x2 coins offer stands beside the money:** its picture and price are just left of the coin pill at the top right on every screen, not in the left menu or under the goal card. (2026-12-24, issue 4298, switch `boostBeside`). Once 2x is bought the same spot shows 3x (2026-12-24, issue 4304). The price stands fully below the coin and its x2, never over them (2026-12-25, issue 4579, switch `boostPriceBelow`)
- **The Starter Pack and the Join group tile stand left of the 2x money** on phones and tablets, never on the right under the goal card, where a thumb turns the camera. (2026-12-25, issue 4579, switch `offerBeside`; a computer and a TV keep the pack's ad under the goal card, a thread's pick)
- **The Starter Pack on the screen is small and near the edge** on every device, and the 2x money's price sits close under its "x2" with no gap and no overlap. (2026-12-29, issue 5134, switch `offerSmall`)
- **The Starter Pack carries its name**: big outlined STARTER PACK words (white and gold) over its small pile and on the Shop's big card, well formatted so it sells. (2026-12-30, issue 5364, switch `starterTitle`)
- **Starter Pack stays plain:** no gold sparkles, rays, glow or shine round the Starter Pack button, tile or card (2026-12-23, issue 4190, switch `starterPlain`) No shadow bar under the cat either (2026-12-24, issue 4294, same switch)
- A HUD button never shows empty. A new HUD button's picture goes in `PreloadRules.HUD_FIRST`. (2026-12-22, issue 3872, switch hudReady)
- One friends button only, in the top row; no friends picture beside the coins: "we don't need that". (2026-12-22, issue 3872, switch oneInvite)
- **The join is quick:** a returning player's menu buttons are all there as soon as the save is in, also after Skip, and the loading screen does not linger. A first session hold (firstCalm, the staged arrival) never runs for a save past its first session. (2026-12-22, issue 3997, switch `joinFast`)
- **After Skip on the loading screen the spa part of the game loads almost at once.** (2026-12-23, issue 4178, switch `skipNow`)
- Bonuses live in the money boosts card, not as HUD chips. Bells are not in the money display: a small gentle side pop, total in the event shop. (2026-12-09)
- **No bells "+N" pop-up at all.** The total stays in the Winter Bells window. (2026-12-25, issue 4585, switch `bellQuiet`; replaces the line below)
- The bells "+N" pop sits right beside the coin amount (just left of the coin pill), slightly bigger than the first side pop (2026-12-21, issue 3759, switch bellBeside)
- No cat face bubbles on the HUD. (2026-11-26)
- Prompts are small buttons in our own look, never big black ones that block the view. (2026-11-24)

## Buttons, colours, text
- **One picture, one meaning:** the pink paw means expedition difficulty only; anything else gets a picture of what it is (CatPass points are pass stars). (2026-12-21, issue 3777, switch `pawLess`)
- **Pick-one choices** (HUD size, songs) use dropdowns with text options, not rows of little picture boxes. (2026-12-09)
- **Colours:** never the pure purple window design again; white and pink theme. (2026-12-09)
- **Can't afford is a clear red,** never a pink. One red for every buy button the player cannot afford yet (`ShortLook`, switch `shortRed`, issue 3372). (2026-12-16) Said again for the wallpapers in Spa decor (2026-12-22, issue 4017, switch `shortEvery`). Any new buy button uses `ShortLook`, and a tap on a red one says how many coins are missing.
- **Something good is green, never red:** a free gift or reward button is green; red means bad or can't afford. (2026-12-21, issue 3750, switch `giftGreen`)
- **Main Quest bar:** green parts are finished quests, the yellow part is the one in progress. (2026-12-28, issue 5044, switch `questBarGreen`)
- **No green on green:** a confirm button never sits on a panel of its own colour, and a coloured button's words are white with a dark outline, never tinted the button's own colour (the pet reveal "Nice!" was missed, issue 3517, switch `inkEvery`). (2026-12-16, said again 2026-12-17)
- **Rarity colours stay true under the theme:** an Epic circle reads purple, not pink. (2026-12-19, issue 3583, switch `epicLilac`)
- **Special never looks like Epic:** each rarity has a colour told apart at a glance; Special is ruby red, not a second purple. (2026-12-29, issue 5219, switch `specialRuby`)
- **Important things in big readable text;** the rest stays small. (2026-12-16)
- **Text never looks doubled** and outlined words have no letter holes. (2026-12-06, 2026-12-15, 2026-12-16) Check: [letter-holes-and-contrast](../recurring/letter-holes-and-contrast.md)
- **Words follow the device:** Tap, Click or Press, and a controller sees its own button pictures. (2026-12-16)
- **Loading screen:** only on joins after the first, quick, a clean Skip that just hides it; rotating tips or update pictures that are there at once, never loading late. (2026-12-09, 2026-12-16)
- **Give up button:** a small Give up button in the bottom left while washing, for a player who wants to stop or is stuck; it sends the cat back to its owner in the waiting area. (2026-12-16, issue 3363, switch giveUp)

Full HUD history and the picks threads made: project memory `hud-layout`.
- **The join group offer has no box:** an open gift crate with fat green FREE under it stands on the screen; a tap opens a bright card with big reward pictures and amounts, a plus between them, and one big Claim hanging over the bottom edge. A join gives 2x coins for 10 minutes, with the time left on the screen, "because then they want to stay". The white card was "a terribly ugly looking white box". The like is asked for with no reward, as Roblox allows none. (2026-12-27, issue 4748, switch `groupGift`; replaces the white tile and the 15 minutes below)
- **The group tile has the Starter Pack's spot first:** a small tile on screen asks new players to join the group (pet crate, 2x coins for 15 minutes) until they join or tap its X; then the Starter Pack takes the spot. (2026-12-25, issue 4507, switch `groupAsk`). It is a tile, not a window: no menu opens by itself still stands.
- **Joining the group gives 3 crates, and the like ask stands beside it:** the free pet card, the town sign and the group tile say 3; under the Join is a kind line asking for a like, with a heart, tied to no reward. (2026-12-25, issue 4511, switch `groupCrates`).
