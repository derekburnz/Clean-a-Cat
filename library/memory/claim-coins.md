---
name: claim-coins
description: Recap lone row left (recapLoneLeft, PR 3775) and Claim coin flight (claimCoins, PR 3797)
---
- Derek 2026-12-21 9:27 AM ET: a lone last coin row on the recap stood centred, "keep them to their sides". Issue 3735, switch recapLoneLeft (recapSide was already taken by the side card), PR 3775: paired lines left aligned (RecapEvenRules.centreLines). Gate scene RecapLoneLeft.
- Gate trap: in the dev switch state (--devstate) every new switch is pinned on, so an older scene checking the switch-off look fails at the dev sizes. Read LiveFlag_<key> and check the on look there (as RecapEvenLone now does).
- Derek 2026-12-21 9:28 AM ET: "satisfying claim click with sound/vfx of money going into balance". Issue 3770, switch claimCoins (needs recapClaim, coinBump), PR 3797. Server pays at wash end, before the card, so the pill holds balance minus card total (CoinBump.hold) from RecapController's handler; Claim! plays uiClick and giftClaim, gold coins arc from the total into the pill, pill counts up with coinPop. Other closes count up at once.
- Open: held number assumes the pay lands before the recap handler. Not seen in Studio yet.
- Style: tests/ and gate scenes are not StyLua checked; run StyLua on src only.
