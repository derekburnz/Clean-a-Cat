---
name: window-parts
description: Derek's calls on what goes inside a window: claims, buttons, rewards, odds, arrows. Read before any window or menu work.
tags: [vault, preferences, ui, menus]
areas: []
match: ["claim", "reward picture", "reward card", "odds", "arrow", "locked", "maxed", "balance", "action button", "step list", "recap"]
---
# Inside a window

One call per line, with its date. His exact words: [history](../history/window-parts.md). Open that only to settle what a line means.

Size, place and opening rules: [menus-and-windows](menus-and-windows.md). Single screens: [menu-screens](menu-screens.md).

- **Claim buttons never take their own row:** the button sits on the card it claims. (2026-12-16) A Claim all has no card: it sits at the top right of its window, beside the tabs, never a row of its own (2026-12-19, issue 3597, switch `claimAllTop`). Said again for Quests (2026-12-21, issue 3780, switch `questClaimRow`); the window's button then shows a small red "!" while anything waits to claim. Every Claim all and Open all shows from the first reward, never only from two (Quests 2026-12-22, issue 3910, switch `questClaimOne`; every window and Crates 2026-12-29, issue 5173, switch `claimAllOne`).
- **The recap button is Claim!** for the reward card; it never walks off to grab the next cat by itself (the "our pick" faces may). (2026-12-16, issue 3333)
- **The step list stays short:** done steps fade out and the rest move up, so it never covers the scene. (2026-12-16, issue 3361)
- **Reward pictures fill their card,** big enough to sell the reward, never a small icon in a big box. (2026-12-16)
- **A Robux price asks to buy at once,** no window in between, the x2 coins button too. (2026-12-23, issue 4135, switch `boostBuyNow`; the Starter Pack the same day, issue 4139). Details open from the "i" only. Never for a crate or any other random item: there the odds come first (`CLAUDE.md` rule 9).
- **A sideways row has arrows at its sides,** and a goal's yellow arrow points to its card inside the menu. (2026-12-24, issue 4290, switch `shelfPages`)
- **A tap answers at once:** Claim, Open and Buy show their result the moment they are tapped, every tap lands; the server confirms after. (2026-12-19, advent Claim, issue 3578; again 2026-12-22, the 7 day board in the spa: "little lag when claiming", issue 3871) Check: [tap-answers-late](../recurring/tap-answers-late.md)
- **Every part says what it is and what it does:** each button, number, badge and reward is clear from its picture and a short word. Rewards say what, how many and the chance, a miss says what it pays; shop items say what they are for. (2026-12-19, expeditions, issues 3571, 3572; travelling stall, issue 3576; Winter Bells and Snow Globe windows) Check: [unclear-menu-parts](../recurring/unclear-menu-parts.md)
- **The main thing to tap looks tappable:** when a picture opens the rest of a window (the Snow Globe), it is shown as a button with a word, not a picture the player must guess at. (2026-12-19)
- **A currency window shows the player's balance in the top right corner;** an end date sits in one clear place near the title. (2026-12-19, Winter Bells window)
- **Odds are easy to read:** a clear odds button (a plain "%" or dice picture with the word Odds) and an odds list in big rows, each with the prize picture, its name and its chance. (2026-12-19, Snow Globe; the Daily "%" badge 2026-12-17, issue 3505)
- **The lower part of a window is as clear as the top:** pity, shard shop and results each get a titled card. (2026-12-19, issue 3587, switch `eventClear`)
- **Claims go oldest first** (the oldest waiting day or gift opens first). (2026-12-16) Not the advent calendar: only today's door (US Eastern date) can be claimed. (2026-12-21, issue 3802, switch `adventToday`)
- **A locked row shows why** it is locked, with a picture. "Locked" alone is not enough: "Needs Cat Hotel" beside the hotel's picture (switch `lockWhy`, issue 3308). (2026-12-16)
- **Big obvious action buttons,** not just small ones at the right side of the box, fine on every device; a ready build is finished from its own row too (switches `bigBuild`, `rowFinish`, issue 3355; since 2026-12-23 the row's Finish gives way to the top bar alone, switch `buildOne`, issue 4141: see menus-and-windows). A prompt that only opens a window opens at a tap, no hold (issue 3346). (2026-12-16)
- **Arrows are real arrows on the exact button** and go once it is started: a ready build points to Upgrades, then to its Finish button (switches `goStarted`, `readyArrow`, issue 3356). (2026-12-16)
- **No goal arrow at something the player cannot afford yet:** Go still opens the window, the arrow comes once the coins are there (switch `goAfford`, issue 4295; the idle hand too, switch `stuckAfford`, issue 4365). (2026-12-24)
- **No arrow at anything the player cannot do now, and none after it is done,** on any guide: a locked row, a busy builder, a gift not ready, nothing to claim, give or fuse. (2026-12-25, issue 4607, switch `arrowGate`)
- Pick-one choices (HUD size, songs) are dropdowns with text options, not rows of little picture boxes. (2026-12-09)
- No coin count in a menu's corner (2026-12-09), except a window that spends its own currency, which shows that balance top right (2026-12-19, below). Volume sliders start at 50%. (2026-12-09)
- No pop-up over a full-screen menu except a warning or a purchase confirmation.
- **A button works on the first tap.** No hidden second-tap step on Finish now (2026-12-21, issue 3808, `finishOneTap`)
- **Never a "+0%" line,** and no button over a card's lines (2026-12-22, issue 3873, switch `petTileClear`)
- **A maxed upgrade stays in the list and says Maxed,** it never disappears (2026-12-16, issue 3362; 2026-12-22, issue 4013, switch `toolsMaxed`). A finished build still leaves the list (`builtGone`).
- **The result card shows one cat picture, the clean one:** no muddy "before" picture beside it and no wipe that plays from dirty to clean (2026-12-23, issue 4173; switch `recapBeforeAfter` stays off)
- **No On, Wear or Use buttons in the Cat Pass:** a claimed look shows its tick and name, and is put on in Looks or Spa decor. (2026-12-30, issue 5342, switch `passNoWear`)
