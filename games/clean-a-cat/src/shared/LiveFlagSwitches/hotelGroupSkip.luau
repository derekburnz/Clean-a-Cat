--!strict
-- hotelGroupSkip: issue 3371: a player in the Creampuff Games group can skip the Cat Hotel build wait; the back door
-- prompt opens a card (by a tap only) that says joining the group does it; the server checks the group
-- (BuildService.onHotelSkip).
return { default = "off" }
