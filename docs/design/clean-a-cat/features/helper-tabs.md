# Helpers window tabs: Helpers and Your tub  (2026-12-08, design task thread, status: draft, not built)

Issue 2214. Switch **`helperTabs`**, off by default (the Helpers button shows in the first session, so rule 16 holds). Needs `helpersWindow` and `workers`; the Your tub tab also needs `tubLook`, `buildCatalogue` and `buildLines`. Numbers are in `tuning.md` section 22.

Where it comes from: the HUD reference review (issue 2193, shared folder `work/2193-hud/barber-takeaways.md` point 5, pictures `barber-refs/b05.png` and `b06.png`). A staff window there has tabs, and one tab is the player's own station with its steps side by side, the later ones locked with the reason shown. We take the tab idea and that row of steps. We do not take the look (colours, stripes, art), the random "Retrain" traits, the XP bars or the per hour numbers.

Layout pictures (rough, sizes and states only, not final art): shared folder `work/2214-helpers-tabs/` (`tub-desktop.png`, `tub-smallphone.png`, `helpers-desktop.png`, `helpers-smallphone.png`, and the mock `helpers-tabs.html`, which runs when put beside `kit.css` in `assets/clean-a-cat/ui/screens/`).

**Hook (one sentence):** one window shows everyone who washes in your spa, your helpers and you, and what makes each of them earn more.

**What is new and what is not**
- New: a strip of two tabs in the Helpers window, and the Your tub tab.
- Not new: the Your tub tab is a second view of the **Tub look line** that the Build window already sells (`BuildRules` `TubLook1` to `TubLook4`, `features/spa-lines.md`). Same ids, same prices, same build times, same tier locks, same `RequestBuild` remote, same save. No new remote, no save change, no new number.
- Why the name fits: the Tub look bonus is paid on cats the player washes by hand only (`SpaService` adds `BuildRules.cataloguePay` on the hand path; `WorkerService` never reads it; `tuning.md` `worker.doubleCoins`). So it is the player's own upgrade, the twin of a helper's Level up.

**Core loop**
- Every 30 seconds: not touched.
- Every session: the player opens Helpers, levels a helper up or starts the next tub step, and sees the next step and what it needs.
- Every week: the locked Marble and Gold cards show the far goal and the spa tier that opens it.

## The tab strip

| Thing | Rule |
|---|---|
| Tabs | Two, in this order: **Helpers**, **Your tub**. Each has a round picture and its word, like the Build window's tabs (`buildTabPics`). Built from the same tab piece as the Build window so both look and behave alike. |
| Pictures | Helpers: the Helpers HUD picture (`Icons`). Your tub: the picture of the look the player has now (table below), so the tab itself shows progress. |
| Opens on | Helpers, every time the window opens. No memory of the last tab. |
| Dot | The Your tub tab wears the Build window's dot when the next step can be bought right now: its row state is `buy`, the player has the coins and a builder is free (`BuildViewRules` row: not `short`, not `busy`). No new mark on the HUD button. |
| When it shows | Only with `helperTabs` on and the Tub look line in the game (`BuildRules.shown("TubLook1")`). Otherwise there is no strip and the window is exactly today's. |
| Title band | Stays "Helpers" with today's badge. |
| Never | The window still opens only from its HUD button. No tab opens by itself, no pop-up, no arrow at the tab in the first session. |

## Helpers tab
Today's rows, unchanged: picture, name, level line, pet box, Takes, Level up, Rename, look button, Lou's pass row. Nothing is added or removed in this issue.

## Your tub tab
From top to bottom: a row of five cards, one line, one big button.

**The five cards** (not pressable; they are the picture of the path):

| Card | Build id | Picture (`Icons`) | Bonus shown | Price | Opens |
|---|---|---|---|---|---|
| Tin | none (the start) | `ShopBuildSecondTub` until Model makes a tin picture | the word "start" | none | always owned |
| Wood | `TubLook1` | `ShopBuildTubLook1` | coin picture +10% | 800 | spa tier 2 |
| Porcelain | `TubLook2` | `ShopBuildTubLook2` | coin picture +15% | 4,000 | spa tier 2 |
| Marble | `TubLook3` | `ShopBuildTubLook3` | coin picture +20% | 12,000 | spa tier 3 |
| Gold | `TubLook4` | `ShopBuildTubLook4` | coin picture +30% | 40,000 | spa tier 3 |

With `spaTiers` off the whole line opens at the Third Tub instead, as in the Build window. The bonus is the best step built, never a sum. Every value above is read from `BuildRules.ITEMS`, `CatalogueRules.PERKS` and `BuildLineRules`; the UI shows what those give and holds no number of its own.

Each card's bottom line shows one state:

| State | Bottom line | Card look |
|---|---|---|
| Built | green tick | white |
| The look the tubs have now | green tick | gold ring round the card |
| Next step, open | coin picture and price | white |
| Being built | the builder's clock and the time left | white |
| Locked by a spa tier | lock and the tier badge with its number (`lockTier`) | greyed |
| Locked by the Third Tub (`spaTiers` off) | lock and the Third Tub picture (`lockIcon`) | greyed |
| Later step, open but not next | coin picture and price | greyed a little |

**The line** under the cards: the current look and what it pays, as picture and digits, for example "Wood tubs: (coin) +10% for every cat you wash". With tin: "Tin tubs" alone.

**The one button** acts on the next step that is not built. Its state comes from that step's `BuildViewRules` row, so it can never disagree with the Build window:

| Row state | Button | Press |
|---|---|---|
| `buy`, enough coins, a builder free | green: step name, coin picture, price | asks the same way a Build window Buy does (`RequestBuild`, through the controller; the UI fires nothing) |
| `buy`, `short` | grey: the same words and price | nothing (as the Build window's grey Buy) |
| `buy`, `busy` (the builder is working) | grey: the builder's face and a small clock | nothing. No pass offer here: the Build window keeps that |
| locked | grey: lock and the tier badge (or the Third Tub picture) | nothing |
| being built | no button: a progress bar with the time left | nothing. Finish now stays in the Build window only, so no Robux price shows in this window |
| all four built | no button: a big tick beside "Gold tubs: (coin) +30%" | none |

Under the button on tall screens only: one small line, "Then (coin) +15%. Takes 5 minutes to build.", from the step's perk and `BuildLineRules` time. Hidden on short phones.

When a step finishes, the tubs change as they do today (`TubLookRules`, `tubLookFx`); the tab only redraws from the server's `Builds` state.

## Sizes and fit
- Window width as today: 900 design px, 860 on a short screen.
- Tall screens: the strip is its own row under the band, 52 design px tall and never under 44 real px, 10 px between the tabs.
- Short phones (a design height under 560, for example 667 by 375): the two tabs sit inside the title band, right of the title, and the band grows from 50 to 60 design px (45 real px at the smallest scale). The window grows by 10 px, not by a whole row, so three helper rows still fit under the coin pill (issue 873). The mock fits both tabs at 667 by 375 with nothing scrolling.
- Cards: five across, 10 px apart, picture 96 by 78 (76 by 60 short). They are not pressable, so the tap rule does not bind them.
- The button: at least 360 wide and 60 tall, one per tab, centred.
- Words never under 14 real px. Every bonus has the coin picture beside its digits; every lock has a picture of what opens it. A child who cannot read still sees: five tubs, ticks on the ones owned, a lock on the far ones, one green button.
- Controller: the tabs move with the same buttons as the Build window's tabs; focus lands on the green button when the Your tub tab opens. Reduced Motion: no tab slide, the content swaps at once.
- UI gate: new scenes for both tabs at every size in dev state, with a long helper name and a 40,000 price.

**First session:** Jo is hired near 1:30, so the Helpers button and both tabs exist in the first minutes. All a new player sees on Your tub is tin with a tick and four locked or priced cards. Nothing points at it and nothing opens by itself. It ships behind `helperTabs`.

**Economy (the template's questions):** 1 and 2: not touched, the line's prices and its coin sink are `spa-lines.md`'s. 3: steps are 10, 15, 20 and 30 percent, all 10 or more. 4: cannot be farmed, the server builds each step once, and the bonus is for hand washes only so the helper guard rail does not move. 5: no Robux on this tab. 6 to 8: no quest. 9: serves "next week" (Marble and Gold in view). 10: nothing is lost by missing a day.

**Monetization, odds, policy:** none. Nothing random, nothing sold for Robux, no timer on the offer.

**Build scope**

| System | Smallest version | Size | Owner |
|---|---|---|---|
| Pure view rules (`HelperTabRules`, with specs) | which tabs show, the dot, the five card states and the button state from the `BuildViewRules` rows of `TubLook1` to `4` | S | ui |
| Window | the strip, the Your tub tab, the short phone band layout, the press wired to the Build controller's buy path; switch `helperTabs` in `LiveFlags.luau` with its go-live line | S | ui |
| UI gate scenes | both tabs, all sizes, dev state | S | ui |
| Tin tub picture | `ShopBuildTubLook0` in the angle of the other four; goes through the image gate | S | model (can follow; the Second Tub picture stands in) |

**Risks**
- Two places to buy the same thing confuse. Mitigation: both read one row and one remote, so they always agree; question 1 below settles whether the Build row stays.
- The extra strip pushes the helper rows off a short phone. Mitigation: the tabs sit in the band there; the gate scenes prove it.
- "Your tub" reads as one tub while the look changes every tub. Mitigation: the line says "for every cat you wash", and the step names say "tubs".

**Out of scope for now:** random helper traits and Retrain, XP bars, coins per hour on a row, a third tab (tools, bows or the tip jar), Finish now or any pass offer in this window, moving the hire pads, new prices.

**Measure:** Tub look steps started per player per day, a clean day before and after `helperTabs` goes on (the coin sink the server already records for each build carries its id: `Telemetry.economy` in `BuildService`). No new event.

**Open questions for the owner**
1. Does the Tub look row stay in the Build window once this tab is on? Recommended: yes for the first version, so nothing moves on players and the off switch is a clean rollback; look again after a week of numbers.
2. Tab name "Your tub" or "My tub"? Recommended: "Your tub", as the town map says "Your spa".
3. The look itself (tab strip and the five cards): OK from the pictures in `work/2214-helpers-tabs/`? Recommended: build from them; the UI thread makes the final HTML mock in `assets/clean-a-cat/ui/screens/` with the real pictures.

**Decision line:** `2026-12-08: The Helpers window gets two tabs, Helpers and Your tub (switch helperTabs, issue 2214). Your tub is a second view of the Tub look line: five cards and one button, same prices, remote and save. Why: the tub bonus pays only on hand washes, so it is the player's own "level up" and belongs beside the helpers'; locked steps in view give a far goal.`
