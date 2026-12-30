--!nocheck
-- CrateOpenAll (issue 4589, switch crateOpenAll; Derek 2026-12-25: "adding an open all button to the top right of crates
-- so that people can just skip everything and give them a summary of what they got from it"). The real controller, its
-- cards from the player's own attributes. Each scene fails on a miss.
--   CrateOpenAll      Open all in the Crates window's title band with five crates held
--   CrateOpenAllOne   one crate held: no Open all (claimAllOne off; on is ClaimAllOne's)
--   CrateOpenAllWait  tapped: it says "..." and the cards stay as they were until the answer
--   CrateHaulFew      the summary of three crates, in the cards' place, no Open all; no tag on a picture (issue 4652)
--   CrateHaulMany     100 crates: every kind of pet, decor and coins, the list scrolled to its end
--   CrateHaulDone     Nice! tapped: the crates are back, all empty, no Open all
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
local DecorCrateRules = h.UIShim.require("ReplicatedStorage.Shared.DecorCrateRules")
local OpenAllRules = h.UIShim.require("ReplicatedStorage.Shared.OpenAllRules")
local Remotes = h.UIShim.require("ReplicatedStorage.Shared.Remotes")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local made = {} -- what the server's NetService makes in the game, taken away in close

-- The tap waits for its remote: with none the scene stood still at it, tested nothing and woke up in another file's
-- scene (issue 4834).
local function remote(name)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
		table.insert(made, folder)
	end
	if folder:FindFirstChild(name) == nil then
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
		table.insert(made, event)
	end
end

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"decorCrates",
	"crateOpenAll",
}

local function check(ok, what)
	if not ok then
		error(`crateOpenAll: {what}`, 0)
	end
end

local function find(name)
	local layer = player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("CrateShelf", true)
	return layer and layer:FindFirstChild(name, true)
end

local function hold(counts, decor)
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, counts[kind] or 0)
	end
	player:SetAttribute(DecorCrateRules.ATTRIBUTE, decor)
end

local function open(counts, decor)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	hold(counts, decor)
	player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, "FishTank,Chandelier")
	Shelf.setPets({ { id = 1, kind = "Clover", star = 1 } })
	Shelf.show()
	h.UIShim.advance(1)
end

local function shown()
	local button = find("OpenAll")
	return button ~= nil and button.Visible
end

local function haul(pets, decor, coins, opened)
	hold({}, 0)
	Shelf.allOpened({ opened = opened, left = 0, pets = pets, decor = decor, coins = coins })
	h.UIShim.advance(0.5)
	check(find("Haul"), "no summary")
	check(not shown(), "Open all shows over the summary")
end

-- (issue 4652) no tag lies on its tile's picture or on the other tag
local function tagsClear()
	local function over(a, b)
		local p, s, q, t = a.AbsolutePosition, a.AbsoluteSize, b.AbsolutePosition, b.AbsoluteSize
		return p.X < q.X + t.X and q.X < p.X + s.X and p.Y < q.Y + t.Y and q.Y < p.Y + s.Y
	end
	local seen = 0
	for _, tile in find("Tiles"):GetChildren() do
		local fresh, count = tile:FindFirstChild("New"), tile:FindFirstChild("Count")
		for _, tag in { fresh, count } do
			seen += 1
			check(not over(tag, tile:FindFirstChild("Pic", true)), `{tag.Name} covers {tile.Name}`)
		end
		check(not (fresh and count and over(fresh, count)), `the tags of {tile.Name} touch`)
	end
	check(seen > 0, "no tag to look at")
end

local FEW = {
	{ kind = "Clover", count = 1, fresh = false },
	{ kind = "Blaze", count = 1, fresh = true },
	{ kind = "Petal", count = 1, fresh = true },
}

return {
	scenes = {
		{
			"CrateOpenAll",
			function()
				open({ normal = 3, garden = 1 }, 1)
				check(shown(), "no Open all with five crates held")
			end,
		},
		{
			"CrateOpenAllOne",
			function()
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_claimAllOne", false) -- dev has it on
				open({ normal = 1 }, 0)
				check(not shown(), "Open all with one crate held")
			end,
		},
		{
			"CrateOpenAllWait",
			function()
				open({ normal = 3, garden = 1 }, 1)
				remote(OpenAllRules.REMOTE)
				Shelf.askAll()
				hold({}, 0) -- the counts come before the summary: the cards wait for it
				check(
					find("Card_normal"):GetAttribute("Count") == 3,
					"the cards moved before the answer"
				)
				check(
					find("OpenAll"):FindFirstChild("Words", true).Text == "...",
					"the tap does not show"
				)
			end,
		},
		{
			"CrateHaulFew",
			function()
				open({ normal = 2, garden = 1 }, 0)
				haul(FEW, {}, 0, 3)
				check(find("Title").Text ~= nil and find("Got_Blaze"), "a pet is missing")
				check(find("Shelf") == nil, "the cards stand under the summary")
				tagsClear()
			end,
		},
		{
			"CrateHaulMany",
			function()
				open({ normal = 40, garden = 30, good = 20 }, 10)
				local pets = {}
				for _, kind in { "normal", "garden", "good" } do
					for i, odd in CrateRules.odds(kind) do
						table.insert(
							pets,
							{ kind = odd.pet, count = 1 + i % 12, fresh = i % 3 == 0 }
						)
					end
				end
				haul(pets, { "FishTank", "Chandelier", "BubbleWallpaper" }, 8750, 100)
				for _, tile in OpenAllRules.tiles({ pets = pets, decor = {}, coins = 0 }) do
					check(find("Got_" .. tile.id), `{tile.id} is missing`)
				end
				tagsClear()
				local list = find("Tiles")
				list.CanvasPosition = Vector2.new(0, list.CanvasSize.Y.Offset)
			end,
		},
		{
			"CrateHaulDone",
			function()
				open({ normal = 2, garden = 1 }, 0)
				haul(FEW, {}, 0, 3)
				h.UIShim.fire(h.UIShim.eventOf(find("Nice"), "Activated"))
				h.UIShim.advance(0.5)
				check(find("Haul") == nil, "the summary stays after Nice!")
				check(find("Card_normal"):GetAttribute("Count") == 0, "the cards are the old ones")
				check(not shown(), "Open all with no crate held")
			end,
		},
	},
	close = function()
		hold({}, nil)
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
		player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, nil)
		h.UI.closeAll()
		for _, each in made do
			each:Destroy()
		end
		table.clear(made)
	end,
}
