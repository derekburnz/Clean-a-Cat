---
name: phone-menu
description: Phone quick menu columns, 2x money and Starter offer tiles at right, x2 picture (issue 3834, phoneMenu)
---
- Derek 2026-12-21 12:46 PM ET (phone, no picture): "rework how menu appears on mobile and move 2x money (and change image) and how starter pack shows". Reading: the left quick menu on phones, the CoinBoost button, the starterTile Starter button. Not the Shop banner (starterHero).
- Built (PR 3846, switch phoneMenu, off, client only): lines share one gap so columns line up (3x2, one line of 6 on A06); CoinBoost and tiled Starter go to HUD/OfferStack at the right under the goal card (QuestTracker.box), stepping left of the jump zone (ShowHowRules.touchZones); 2x picture = coin pill coin + big green "x2" drawn in code (Icons Boost2x/3x/4x), no upload. Rules in shared/PhoneMenuRules. Placement and picture are the thread's picks.
- Gate traps: dev state turns phoneMenu on, so ThumbClearSeven expects 6 menu buttons on a phone; at phonecomfort (Largest text) the corner tile's word ran 5 px off screen, OfferStack now keeps words on screen. Turning questTracker off in a scene did not hide the goal card.
- Pictures: shared folder work/3834-phone-menu/.
- PR 3846 merged 2026-12-21 1:32 PM ET.
- Issue 3838 hudStaged (PR 3848, off, first session): only when firstCalm ends with FirstCatWashed true (gate resets call setFirstCalm(false) without it, so no stage there), buttons arrive one per 1.2 s from Suds's naming card close (cap 20 s); CoinBoost and Starter (and the tablet ad) wait for the first customer recap close (UI.recapClosed from RecapController). Gate picture after settle shows 2 buttons: the gate's settle time runs the next step.
