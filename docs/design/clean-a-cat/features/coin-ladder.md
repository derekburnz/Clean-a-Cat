# Coin ladder prices (issue 2357)

Derek, 2026-12-08: "try to make 2x coins at least 10 robux for now". Source: `docs/growth/monetization-deep-dive.md` section 4, pick 1.

| Step | Pass key | What it does | Regular | Launch sale | Switch |
|---|---|---|---|---|---|
| 2x Coins | DoubleCoins | every cat pays double (hand washes; helpers too with `coinsAll`) | 10 | 10, never cut (`SaleRules.NO_SALE`) | `passes` |
| 3x Coins | TripleCoins | pays triple in place of double, offered once 2x is owned | 39 | 19 | `coinLadder` |
| 4x Coins | QuadCoins (not built) | pays 4 times in place of triple, offered once 3x is owned | 79 | 39 | new, its own key |

- Game passes: bought once, kept for good. Nothing random, so no odds rule.
- One card shows only the next step (`Passes.offered`, `CoinOfferRules`); the server refuses a step whose step below is not owned.
- Price optimization off on every pass and product, live and dev (Derek 2026-12-08: "for everything for now turn off price optimization"). Managed pricing is not adopted on either experience; every item reads `isManagedPricingEnabled` false.
- Prices live in `SaleRules.REGULAR_PASSES` and `tools/opencloud/store-setup.py` (`PASSES`, `NO_SALE`); change both together.
- 4x Coins needs a gameplay build: pass key, `Passes.offered`/`handExtra`/`helperExtra`/`handLine`, shop card picture, its switch and go-live line, then the pass made on dev and live at 79.

## Where it stands (2026-12-08)
- Dev: 2x Coins pass 2098734880 set to 10 in Creator Hub. 3x is still at its old sale price 50 until store-setup `sale-prices` (or `regular-prices`) runs after this merges.
- Live: 2x Coins pass 2114369198 made at 10, **off sale** until a live publish has its id (this PR) and `passes` is on live; then turn on "Item for sale". No other pass or product exists on live yet.
