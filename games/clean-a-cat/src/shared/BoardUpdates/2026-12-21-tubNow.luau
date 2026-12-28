--!strict
-- Tub looks built at once (issue 3729)
return {
	icon = "ShopBuildTubLook4",
	name = "New tubs right away",
	date = "2026-12-21",
	flag = "tubNow",
	untilFlag = "buildInstant", -- (issue 4734) no build takes time then
	line = "Buy a new tub look and it changes at once.",
	more = "Wood, porcelain, marble and gold tubs no longer wait for the builder.",
}
