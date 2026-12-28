--!strict
-- Spa Level 2 builds in 30 seconds (issue 4289)
return {
	icon = "ShopBuildSpaTier2",
	name = "Quick Spa Level 2",
	date = "2026-12-24",
	flag = "spaQuick",
	untilFlag = "buildInstant", -- (issue 4734) no build takes time then
	line = "Spa Level 2 builds in 30 seconds.",
	more = "No more 5 minute wait for your bigger spa.",
	small = true,
}
