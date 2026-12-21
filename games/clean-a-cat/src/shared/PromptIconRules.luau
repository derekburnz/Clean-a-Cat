--!strict
-- PromptIconRules (switch promptIcons, issue 3839): the picture in front of a world prompt pill's words, so a kid who
-- cannot read still knows what the pill does (game rule: UI works from pictures alone). The first minute pass on a
-- small Android phone (issue 3685, finding 4) found the opening's pills words only: "Open!", "Pick up", "Wash him",
-- "Take", "Put in tub". PromptController reads this for a pill with no PillIcon of its own and no take badge.
--
--   PromptIconRules.pick(actionText)   the UI/HUD/Icons name for that pill's words, or nil for none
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
}) :: { [string]: string }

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
	return PromptIconRules.PICKS[PromptIconRules.key(actionText)]
end

return PromptIconRules
