--!strict
-- snowCrate: (issue 2673; spec docs/design/clean-a-cat/features/snow-crate.md) the Snow Crate, kind snow: eight winter
-- pets (Flurry, Mitten, Pom, Tassel, Frost, Sleet, Icicle, Snowball) at 42, 28, 18, 9 and 3% with the luck counter
-- (CrateRules). Earned only, never sold: 500 bells each at the Event Booth (BuySnowCrate, at most 4 an event, save
-- field bellsSnow; BellService) and one on top of advent doors 12 and 22 (AdventRules.SNOW_DOORS). While a winter
-- event runs a Snow pet adds 10 to 25% more bells to every task, from any slot, at most +40% together, inside the 350
-- daily cap, the part bell kept in bellsDay.part (PerkRules.bells, ChristmasRules.withBells); any other time it gives
-- its rarity's tips. The kind is known with the switch off, so a held one is never lost. Needs pets and christmasEvent
-- for its sources, crateShelf for its card (issue 2674).
return { default = "off" }
