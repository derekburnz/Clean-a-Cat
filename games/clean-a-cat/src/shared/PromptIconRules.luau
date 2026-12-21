--!strict
-- PromptIconRules (switch promptIcons, issue 3839): the picture in front of a world prompt pill's words, so a kid who
-- cannot read still knows what the pill does (game rule: UI works from pictures alone). The first minute pass on a
-- small Android phone (issue 3685, finding 4) found the opening's pills words only: "Open!", "Pick up", "Wash him",
-- "Take", "Put in tub". PromptController reads this for a pill with no PillIcon of its own and no take badge.
--
--   PromptIconRules.pick(actionText)   the UI/HUD/Icons name for that pill's words, or nil for none: the whole words
--                                       in PICKS first, then the first of STARTS they begin with ("Buy Pro Brush")
--
-- Every picture is an uploaded, group-owned HUD icon already on main; no new upload. Pure, no switch read here.
local PromptIconRules = {}

PromptIconRules.FLAG = "promptIcons"

-- words (lower case, end marks dropped) -> UI/HUD/Icons IMAGES name. One line per pill the game makes.
PromptIconRules.PICKS = table.freeze({
	-- the opening (Effects/OpeningScene, Controllers/OpeningController)
	["open"] = "Gift", -- the box on the street: a wrapped present says "open me"
	["pick up"] = "Hand", -- the kitten in the box: the show-how paw, as the take button (PawLess take)
	["pick him up"] = "Hand",
	["wash him"] = "QuestWash", -- set him down in the tub: a cat in a bath (PawLess wash)
	-- the spa (Controllers/CarryController, QueuePickController, ScrubController, FriendWashController)
	["take"] = "Hand", -- a counter cat (the take pill draws its own badge; this is for takePill off)
	["take cat"] = "Hand",
	["put in tub"] = "Station", -- the tub
	["put back"] = "Drop", -- CarryController also sets PillIcon to the same
	["wash"] = "QuestWash",
	["wash next"] = "QuestWash",
	["help wash"] = "QuestWash",
	-- crates (Controllers/CrateController)
	["open crate"] = "Crate",
	["look inside"] = "Crate",
	-- the town and the boards (coordinator 2026-12-21: every world pill, not only the first minute)
	["shop"] = "Shop", -- the Travelling Stall (TownStallController)
	["codes"] = "TownPinCodes", -- the codes stand (StreetDressController)
	["tell us"] = "TownPinFeedback", -- the feedback mailbox
	["look"] = "Zoom", -- a board (BoardController) and the treats board before a claim
	["claim"] = "Gift", -- the treats board with a gift ready
	["like"] = "Heart", -- another player's spa (SpaHeartController)
	["free gift"] = "Gift", -- the free pet stand (GiftController)
	["free gifts"] = "Gift",
	["free pet"] = "Gift",
	-- the spa's own stands
	["give a pet"] = "Pets", -- a helper's pet (WorkerController)
	["level up"] = "TabUpgrades",
	["see in build"] = "Build", -- the back door (ExpansionController)
	["skip the wait"] = "Skip",
	["tell me when it's done"] = "Bell", -- a build's bell (BuildBoardController)
	["front desk"] = "Hotel", -- the hotel (HotelController)
	["book a stay"] = "Hotel",
	["collect all"] = "Gift",
	["expeditions"] = "TownMap", -- the Expedition Desk: pets go out on the map
}) :: { [string]: string }

-- word starts (lower case) -> picture, for words with a name or price in them; the first that fits wins.
PromptIconRules.STARTS = table.freeze({
	{ "buy ", "Coins" }, -- "Buy Pro Brush", "Buy Silk bow" (ToolsBoardController)
	{ "building ", "Build" }, -- "Building Dryer" (BuildBoardController)
	{ "build ", "Build" }, -- "Build Dryer", "Build the Cat Hotel · 500 coins"
	{ "hire ", "Helper" }, -- "Hire Jo" (WorkerController)
	{ "takes:", "Helper" }, -- a helper's mode, "Takes: any cat"
	{ "finish now", "Finish" }, -- "Finish now with your saved finish" (BuildBoardController, ExpansionController)
	{ "unlock", "Lock" }, -- "Unlock · 1,000 coins" (ExpansionRules.promptText)
}) :: { { string } }

-- The words as PICKS keys them: lower case, outer spaces and end marks (! . ?) dropped.
function PromptIconRules.key(actionText: string): string
	local words = string.lower(actionText)
	words = string.gsub(words, "^%s+", "")
	words = string.gsub(words, "[%s!%.%?]+$", "")
	return words
end

function PromptIconRules.pick(actionText: string?): string?
	if type(actionText) ~= "string" then
		return nil
	end
	local words = PromptIconRules.key(actionText)
	local whole = PromptIconRules.PICKS[words]
	if whole then
		return whole
	end
	for _, start in PromptIconRules.STARTS do
		if string.sub(words, 1, #start[1]) == start[1] then
			return start[2]
		end
	end
	return nil
end

return PromptIconRules
