--!strict
-- passChristmas: (with christmasEvent and catPass; issue 2207) the Christmas Pass rewards: while Winter Bells runs,
-- the CatPass free track gives a Santa hat, Knit scarf, Elf hat and the Wreath (they count for the collection luck),
-- 450 bells on levels 4, 13 and 27, and 300 bells on levels 9 and 21 standing in for 3 snow globe rolls until the
-- globe has a picture; the paid track gives Reindeer antlers, Snowflake collar, Lit tree, String lights and Snowy
-- roof (looks only, no luck) with its own outfit or walls as well; an item owned already or a claim after the event
-- gives the level's own reward; level count, points, price, coins, Finish now, Royal Crates and the pet unchanged;
-- claimed levels keep what they gave (CatPassRules, CatPassService, BellService.fromPass); server and client; off by
-- default
return { default = "off" }
