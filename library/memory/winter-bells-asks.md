---
name: winter-bells-asks
description: Derek's Winter Bells asks 2026-12-21 (PR 3782): gift green, no crate cap, free globe roll, globe tidy, roll anywhere
---
Derek 2026-12-21 9:38 to 9:51 AM ET, one PR 3782, one switch each, all off by default:
- giftGreen (issue 3750): booth daily gift "Take 50" green, not red ("green if its smth good"). Vault ui-and-look line.
- snowNoCap (3751): no 4 an event Snow Crate cap ("don't put a cap on buying"); ChristmasRules.canBuySnow/snowBought take noCap; booth row drops "N of 4".
- globeGift (3752): one free Snow Globe roll per player, once ever (top-level save field bellsGlobeGift: Review-QA caught that a key inside bellsGacha is dropped by old servers' clean on every roll; EventGachaRules.giveWelcome, same token as Christmas Pass free rolls). Given when the globe first opens for them (join or switch on), not on first window open: thread's reading, no new remote. Red "!" on the booth's Snow Globe Open while free rolls wait (OpenSpot wrapper so the dot is outside the button's list layout).
- globeTidy (3753): no result tile row, shard shop above the pity bar on beige FFF4E0, white tiles. "Legendary pity" wording ships with no switch.
- rollAnywhere (3774): rolls, shard buys, Snow Crate buys skip BellService.atBooth (BellService.buyReach).
- Red x5/x10 prices in his picture are the can't-afford red (shortRed), left as is.
Traps: StyLua from the rokit cache (/root/.cache/cleanacat-tools/stylua-2.1.0) reformats some main test files; only format your own files. prepush --screens reruns the quick set first, over 10 min: run it in the background.
