--!strict
-- The Cat Hotel builds in 10 seconds (issue 4188)
return {
	icon = "ShopBuildCatHotel",
	name = "Cat Hotel in a flash",
	date = "2026-12-23",
	flag = "hotelQuick",
	untilFlag = "buildInstant", -- (issue 4734) no build takes time then
	line = "The Cat Hotel builds in 10 seconds.",
	more = "No more 20 minute wait. Build it at Spa Level 2 and go right in.",
	small = true,
}
