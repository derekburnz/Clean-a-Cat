--!strict
-- hotelPath: (issue 2990): Cat Hotel playroom guests walk round the room's pieces (cat trees, beds, the tunnel's
-- sides, bowls, the condo, scratching posts, toys, the desk) on their way between play spots, and into the tunnel by
-- an end, instead of a straight line through them. The server finds the way (shared/HotelPathRules, from the room's
-- PlayBlocks) and times the walk by it; HotelController and Effects/HotelStroll walk it. Needs hotelPlay.
return { default = "off" }
