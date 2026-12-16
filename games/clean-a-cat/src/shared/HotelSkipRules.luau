--!strict
-- HotelSkipRules (switch hotelGroupSkip, issue 3371; Derek 2026-12-16: "put that cat hotel like the first goal after
-- getting tier 2 and give them an option to skip cat hotel wait if they join group make it obvious thats what it does
-- even if its a pop up if needed"). A player in the group skips the Cat Hotel's build wait for free. The back door's
-- prompt opens a card on a tap, never by itself; the card says in plain words that joining the group does it. The
-- server asks Roblox whether the player is in the group (BuildService), so the client's word counts for nothing.
-- Pure words and switch names; nothing here decides an outcome.
local HotelSkipRules = {}

HotelSkipRules.FLAG = "hotelGroupSkip"
HotelSkipRules.REMOTE = "RequestHotelSkip" -- () once the card's Join button was pressed

HotelSkipRules.PROMPT = "Skip the wait" -- the back door prompt while the hotel builds
HotelSkipRules.TITLE = "Skip the Cat Hotel wait"
HotelSkipRules.BODY = "Join our group and the Cat Hotel is built right now, for free."
HotelSkipRules.JOIN = "Join the group"
HotelSkipRules.LATER = "No thanks"
HotelSkipRules.NOT_YET = "Join the group to skip the wait"
HotelSkipRules.DONE = "Thanks for joining! The Cat Hotel is ready"

return table.freeze(HotelSkipRules)
