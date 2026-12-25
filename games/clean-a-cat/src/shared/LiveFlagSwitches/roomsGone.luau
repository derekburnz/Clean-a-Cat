--!strict
-- roomsGone: (issue 4441) while pet expeditions run the Cat Hotel (hotelExpeditions), Hotel Rooms 3 and 4 are out of
-- the game, as nobody books a stay any more and an extra room did nothing: not offered in the Build window, a room
-- still building ends and frees the builder, and a save that built one gets its coins back once (BuildRules.oldRefund,
-- as the VIP Room did). The Cat Hotel row says it opens expeditions, not that cats stay and pay. Read by BuildRules
-- (hiddenWhen), BuildService and BuildViewRules.
return { default = "off" }
