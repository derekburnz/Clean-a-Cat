--!strict
-- hotelPlay (issues 2544, 2545, 2546): the Cat Hotel as one open playroom twice as deep, no stalls
-- (CleanACat_Area_HotelPlay, HotelRules.playHere), only on the walk-in plots (spaInside). The guests wander between
-- free play spots, one cat a spot (HotelPlayRules, HotelService, HotelController), and a finished stay waits on the
-- check-out rug by the front desk. Stays, pay, rewards and saves are unchanged. Needs catHotel and expansionDoor.
return { default = "off" }
