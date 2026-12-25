---
name: window-parts
description: Derek's calls on what goes inside a window: claims, buttons, rewards, odds, arrows. Read before any window or menu work.
tags: [vault, preferences, ui, menus]
areas: []
match: ["claim", "reward picture", "reward card", "odds", "arrow", "locked", "maxed", "balance", "action button", "step list", "recap"]
---
# Inside a window

Size, place and opening rules: [menus-and-windows](menus-and-windows.md). Single screens: [menu-screens](menu-screens.md).

- **Claim buttons never take their own row:** the button sits on the card it claims. (2026-12-16) A Claim all has no card: it sits at the top right of its window, beside the tabs, never a row of its own: "add claim all to top right of index instead of in its own row" (2026-12-19, issue 3597, switch `claimAllTop`). Said again for Quests: "move claim all for quests menu to be in line with the today/thisweek/awards just on the right of it not its own claim all row" (2026-12-21, issue 3780, switch `questClaimRow`); the window's button then shows a small red "!" while anything waits to claim. The Quests one shows from the first reward: "even if there is only 1 thing to claim in quests show the claim all button" (2026-12-22, issue 3910, switch `questClaimOne`).
- **The recap button is Claim!** for the reward card; it never walks off to grab the next cat by itself (the "our pick" faces may). (2026-12-16, issue 3333)
- **The step list stays short:** done steps fade out and the rest move up, so it never covers the scene. (2026-12-16, issue 3361)
- **Reward pictures fill their card,** big enough to sell the reward, never a small icon in a big box. (2026-12-16)
- **A Robux price asks to buy at once,** no window in between: the x2 coins button "should just prompt you with the buy for 5 robux right away not take you to this pop up" (2026-12-23, issue 4135, switch `boostBuyNow`; the Starter Pack the same day, issue 4139). Details open from the "i" only.
- **A sideways row has arrows at its sides,** and a goal's yellow arrow points to its card inside the menu: "maybe make side arrows like the battlepass to click along it" (2026-12-24, issue 4290, switch `shelfPages`)
- **A tap answers at once:** Claim, Open and Buy show their result the moment they are tapped, every tap lands; the server confirms after. (2026-12-19, advent Claim, issue 3578; again 2026-12-22, the 7 day board in the spa: "little lag when claiming", issue 3871) Check: [tap-answers-late](../recurring/tap-answers-late.md)
- **Every part says what it is and what it does:** each button, number, badge and reward is clear from its picture and a short word. Rewards say what, how many and the chance, a miss says what it pays; shop items say what they are for. "some of the reward details are not described well" (2026-12-19, expeditions, issues 3571, 3572); "shows items better and more clearly what they do/are for" (2026-12-19, travelling stall, issue 3576); on the Winter Bells and Snow Globe windows "its not clear what epic / the crate even is ... not sure what +50 or the calendar buttons are for" (2026-12-19). Check: [unclear-menu-parts](../recurring/unclear-menu-parts.md)
- **The main thing to tap looks tappable:** when a picture opens the rest of a window (the Snow Globe), it is shown as a button with a word, not a picture the player must guess at. "the gacha globe isnt even clear your supposed to click into that" (2026-12-19)
- **A currency window shows the player's balance in the top right corner;** an end date sits in one clear place near the title. (2026-12-19, Winter Bells window)
- **Odds are easy to read:** a clear odds button (a plain "%" or dice picture with the word Odds) and an odds list in big rows, each with the prize picture, its name and its chance. (2026-12-19, Snow Globe; the Daily "%" badge 2026-12-17, issue 3505)
- **The lower part of a window is as clear as the top:** pity, shard shop and results each get a titled card. "the bottom of the snow globe menu is poorly designed", "no need for the bottom part of the menu to be so unclear also for gacha" (2026-12-19, issue 3587, switch `eventClear`)
- **Claims go oldest first** (the oldest waiting day or gift opens first). (2026-12-16) Not the advent calendar: only today's door (US Eastern date) can be claimed. "don't let users claim previous days for advent just their current day" (2026-12-21, issue 3802, switch `adventToday`)
- **A locked row shows why** it is locked, with a picture. "Locked" alone is not enough: "Needs Cat Hotel" beside the hotel's picture (switch `lockWhy`, issue 3308). (2026-12-16)
- **Big obvious action buttons,** "not just small in the right side of box", fine on every device; a ready build is finished from its own row too (switches `bigBuild`, `rowFinish`, issue 3355; since 2026-12-23 the row's Finish gives way to the top bar alone, switch `buildOne`, issue 4141: see menus-and-windows). A prompt that only opens a window opens at a tap, no hold (issue 3346). (2026-12-16)
- **Arrows are real arrows on the exact button** and go once it is started: a ready build points to Upgrades, then to its Finish button (switches `goStarted`, `readyArrow`, issue 3356). (2026-12-16)
- **No goal arrow at something the player cannot afford yet** ("dont show arrows for build goals unless player can afford"): Go still opens the window, the arrow comes once the coins are there (switch `goAfford`, issue 4295; the idle hand too, switch `stuckAfford`, issue 4365). (2026-12-24)
- Pick-one choices (HUD size, songs) are dropdowns with text options, not rows of little picture boxes. (2026-12-09)
- No coin count in a menu's corner (2026-12-09), except a window that spends its own currency, which shows that balance top right (2026-12-19, below). Volume sliders start at 50%. (2026-12-09)
- No pop-up over a full-screen menu except a warning or a purchase confirmation.
- **A button works on the first tap.** No hidden second-tap step on Finish now: "sometimes top finish button ... doesn't always work right away" (2026-12-21, issue 3808, `finishOneTap`)
- **Never a "+0%" line,** and no button over a card's lines: "this pet said +0% money which looks bugged", "fuse showing overtop of buffs" (2026-12-22, issue 3873, switch `petTileClear`)
- **A maxed upgrade stays in the list and says Maxed,** it never disappears: "when its maxed switch the buy button to be a Maxed" (2026-12-16, issue 3362), "bow upgrade in tools dissapeared instead of showing" (2026-12-22, issue 4013, switch `toolsMaxed`). A finished build still leaves the list (`builtGone`).
- **The result card shows one cat picture, the clean one:** no muddy "before" picture beside it and no wipe that plays from dirty to clean: "the showing dirty to clean on goal sign is not needed just show the clean picture after in top left without the loading from dirty to clean animation" (2026-12-23, issue 4173; switch `recapBeforeAfter` stays off)
