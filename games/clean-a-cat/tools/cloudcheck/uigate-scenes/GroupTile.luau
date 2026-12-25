--!nocheck
-- GroupTile (issue 4507, switch groupAsk): the group tile has the Starter Pack's spot on every screen. Each scene fails
-- (a script error, which the gate counts) when the tile is not on screen, when the pack's ad or tile shows with it, or
-- when it stands over the goal card; GroupTileGone when the pack does not get the spot back after the X.
-- GroupTileCoins is the tile while the coin boost is not running: +150 coins in its place.
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local function hud(name)
	return h.UIShim.require(HUD .. name)
end

local function packShown()
	if hud("StarterAd").shown() then
		return true
	end
	local button = hud("StarterAd").tiled() and hud("SideButtons").find("Starter")
	return button and button.Visible
end

local function setUp()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterSolid",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"starterTile",
			"thumbClear",
			"coinBoostButton",
			"phoneMenu",
			"groupAsk",
			"groupCrates",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 2, 0, false, 3))
	h.UIShim.advance(0.5)
	if not packShown() then
		error("groupAsk: the scene has no Starter Pack to replace")
	end
end

local function check()
	local tile = hud("GroupTile").box()
	if tile == nil or tile.AbsoluteSize.X <= 0 then
		error("groupAsk: no group tile on screen")
	end
	if packShown() then
		error("groupAsk: the Starter Pack shows with the group tile")
	end
	local card = hud("QuestTracker").box()
	if card then
		local a, as, b, bs =
			tile.AbsolutePosition, tile.AbsoluteSize, card.AbsolutePosition, card.AbsoluteSize
		if a.X < b.X + bs.X and b.X < a.X + as.X and a.Y < b.Y + bs.Y and b.Y < a.Y + as.Y then
			error("groupAsk: the group tile stands over the goal card")
		end
	end
end

local function scene(boost)
	return function()
		setUp()
		h.UI.setGroupTile({ boost = boost, crates = 3 })
		h.UIShim.advance(2.5)
		check()
	end
end

return {
	scenes = {
		{ "GroupTile", scene(true) },
		{ "GroupTileCoins", scene(false) },
		{
			"GroupTileGone",
			function()
				scene(true)()
				h.UI.setGroupTile(nil)
				h.UIShim.advance(0.5)
				if hud("GroupTile").box() or not packShown() then
					error("groupAsk: the Starter Pack did not get its spot back")
				end
			end,
		},
	},
}
