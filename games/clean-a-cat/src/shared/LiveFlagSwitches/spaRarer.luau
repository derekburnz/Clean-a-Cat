--!strict
-- spaRarer: (issue 5218; Derek 2026-12-29: "make that actually true with each spa tier more rare cats common more
-- often") each Spa Level brings Rare, Epic and Legendary customers more often (CatRules.LEVEL2_TIERS and LEVEL3_TIERS;
-- a Legendary 3.5, 5 and 7 in 100 at a new spa), and the Build window says so: the Spa Level bar shows a Rare, an Epic
-- and a Legendary cat with the chances the next level brings. The first customer to walk in after Spa Level 2 brings
-- the Legendary Rainbow, with the special visitor's star, glow and chime and one notice; helpers leave it to the
-- player. A spa at Level 2 that never washed a Legendary gets one too, once a visit. Server SpaRarerService and
-- SpaService, client UI/RarerCats, BuildSide and VisitorController, rules SpaRarerRules. Needs spaTiers, payBalance
-- and legendLess. Nothing saved: off, every spa rolls Level 1's chances again.
return { default = "off" }
