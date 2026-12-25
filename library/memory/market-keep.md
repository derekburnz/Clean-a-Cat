---
name: market-keep
description: Market window keeps its cards between opens (issue 4288, marketKeep, PR 4327)
---
- The Market built 553 pieces on every open and on every coin change while open. Switch marketKeep keeps the cards: opening again builds 0; coins, a price tap, a buy or new stock redraw only changed cards. Leak check cap 610 to 10.
- Not covered: the first open, a screen size change and Back from the odds list still draw it all (about 550, 220 of them TextInk's letter hole plugs).
- Pattern: one key per card from every tile field plus one key for sizes and switches (StallCard `tileKey`, `gridKey`). Gate scenes MarketKeep and MarketKeepStock compare the kept window piece by piece with one drawn whole.
- Trap: in the gate, tostring of some Color3 values prints a table address; compare R, G, B.
- `prepush.sh --screens` took 24 min here on 2026-12-24 for 20 scenes, not 8.
- Dev only until Derek lifts the 2026-12-24 live freeze.
