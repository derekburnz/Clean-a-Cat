# Rarer cats with each Spa Level (2026-12-29, status: built, switch `spaRarer`, off by default)

Derek, 2026-12-29: "make that actually true with each spa tier more rare cats common more often". Percent for Common, Uncommon, Rare, Epic, Legendary. Works on top of `payBalance` and `legendLess`; the stars a step starts at do not change.

| Star step | Spa Level 1 (as before) | Spa Level 2 | Spa Level 3 |
|---|---|---|---|
| 0 stars | 36, 30, 21.5, 9, 3.5 | 29, 30, 24, 12, 5 | 24, 30, 24.5, 14.5, 7 |
| 45 stars | 31, 30, 24, 11, 4 | 24, 30, 26.5, 14, 5.5 | 19, 30, 27, 16.5, 7.5 |
| 120 stars | 25, 30, 27, 13, 5 | 18, 30, 29.5, 16, 6.5 | 13, 30, 30, 18.5, 8.5 |

- **Coins:** with section 24's sum (13.6 flat coins a card) the average customer pays 42.6 at Level 1, 46.0 at Level 2 (+8%) and 49.2 at Level 3 (+15%) for a new spa, and a little less extra at more stars. A rarer cat also takes longer to wash, so an hour gains less than that. It is what the level buys, so no pay comes down.
- **Special visitors** come on a clock, not from this table (issue 5214 adds about 5% on its own).
- **The Legendary after Spa Level 2:** once, `Rainbow`, dirt level 3 (a Legendary rolls 3 or 4). About 90 coins on its card before bonuses.
- **Room for Lucky Day:** a Rare or better is at most 57 in 100, under the rush cap of 60.
- **What the player sees:** the Spa Level bar in Build shows a Rare, an Epic and a Legendary cat with the chances the next level brings. The Legendary walks in with the special visitor's star, glow and chime, and one notice. It waits as long as a special visitor (185 seconds before patience bonuses), and comes again about a minute after it leaves unwashed (issue 5351).

Code: `CatRules.LEVEL2_TIERS`, `CatRules.LEVEL3_TIERS`, `SpaRarerRules.luau`. Section 24 is `../tuning.md`'s.
