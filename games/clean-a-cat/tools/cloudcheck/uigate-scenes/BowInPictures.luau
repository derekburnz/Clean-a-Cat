--!nocheck
-- BowInPictures (issue 4165, switch bowInPictures; Derek, 2026-12-23: "the bow is missing from pictures of cats"):
-- the bow tied on in a wash is in the washed cat's pictures. The recap's clean picture (the before and after pair on
-- the card, and the single portrait on the strip) and the photo's big print each hold the bow's own picture over the
-- portrait; each scene fails (a script error, which the gate counts) when the bow is missing, hangs out of its
-- picture, sits on the muddy before picture, or the after picture's sparkle sits on it. The last scenes fail when a
-- wash with no bow, or the kitten, gets one. The bow pictures have no ids until their group upload, so the scenes
-- give two of them a stand-in id and take it back in close.
-- (bowRoom, issue 4492) the print of a cat with a head piece: the portrait moves over to make room for the bow.
local h = ...

local Players = game:GetService("Players")

local BigPrint = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Effects.BigPrint")
local Portraits = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Portraits")

local STAND_IN = "rbxassetid://1" -- any id: the gate draws boxes, not pictures
local KEYS = { "BowWorn_MintDouble", "BowWorn_SkyGoldenNoFan" }
local LAYER = "CleanACat_Fx_PhotoFlash"
local kept = nil
local shown = nil
local model = nil

local function ids()
	if kept == nil then
		kept = {}
		for _, key in KEYS do
			kept[key] = Portraits.IMAGES[key]
		end
	end
	for _, key in KEYS do
		Portraits.IMAGES[key] = STAND_IN
	end
end

local function find(name)
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			local seen = true
			local up = piece.Parent
			while up and up:IsA("GuiObject") do
				if not up.Visible then
					seen = false
					break
				end
				up = up.Parent
			end
			if seen then
				return piece
			end
		end
	end
	return nil
end

local function overlap(a, b)
	local a1, a2 = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
	local b1, b2 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	return a1.X < b2.X and b1.X < a2.X and a1.Y < b2.Y and b1.Y < a2.Y
end

-- The bow in `holder`'s portrait: there, a picture, at least 12 px, on the portrait's top right, inside its tile.
local function bowIn(holder, what)
	local tile = holder and holder:FindFirstChild("Portrait", true)
	local bow = tile and tile:FindFirstChild("WornBow")
	if not bow or not bow:IsA("ImageLabel") or bow.Image == "" then
		error(`bowInPictures: no bow in {what}`)
	end
	local at, size = bow.AbsolutePosition, bow.AbsoluteSize
	local t1, t2 = tile.AbsolutePosition, tile.AbsolutePosition + tile.AbsoluteSize
	if size.X < 12 then
		error(string.format("bowInPictures: the bow in %s is %.0f px", what, size.X))
	end
	local middle = at + size / 2
	if middle.X <= (t1.X + t2.X) / 2 or middle.Y >= t1.Y + (t2.Y - t1.Y) * 0.6 then
		error(`bowInPictures: the bow in {what} is not on the head's top right`)
	end
	if middle.X > t2.X or middle.Y < t1.Y then
		error(`bowInPictures: the bow in {what} is out of its picture`)
	end
	return bow
end

local function noBow(what)
	h.UIShim.advance(1.5)
	if find("WornBow") then
		error(`bowInPictures: a bow drawn for {what}`)
	end
end

local function recap(full, worn)
	h.flag("recapCard", true)
	h.hud(true)
	h.UI.setCoins(999999)
	h.UI.showRecap({
		cat = "Marshmallow",
		rarity = "Legendary",
		coins = 80,
		bow = 4,
		bowTier = "Silk",
		tip = 15,
		bonus = 12,
		stars = 5,
		isNew = true,
		full = full,
		arrived = 3,
		worn = worn,
	})
	h.UIShim.advance(1.5) -- past the pop-in and the wipe
end

-- The pair on the card or the strip: the bow on the clean picture only, the sparkle clear of it.
local function pair(full)
	h.flag("bowInPictures", true)
	h.flag("recapBeforeAfter", true)
	ids()
	recap(full, "BowMintDouble")
	local both = find("BeforeAfter")
	if not both then
		error("bowInPictures: no before and after pair on the recap")
	end
	local bow = bowIn(both:FindFirstChild("After"), "the recap's clean picture")
	if both.Before:FindFirstChild("WornBow", true) then
		error("bowInPictures: the muddy before picture wears the bow")
	end
	local sparkle = both.After:FindFirstChild("SparkleMark")
	if sparkle and overlap(sparkle, bow) then
		error("bowInPictures: the sparkle sits on the bow")
	end
end

-- A wash model in the world wearing bow `id`, as Spa/BowFit leaves it.
local function washed(name, id)
	if model then
		model:Destroy()
	end
	model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Cat", string.match(name, "^CleanACat_Cat_(%a+)"))
	local head = Instance.new("Model")
	head.Name = name .. "_Head"
	head.Parent = model
	if id then
		local bow = Instance.new("Model")
		bow.Name = "WornBow"
		bow:SetAttribute("BowId", id)
		bow.Parent = head
	end
	model.Parent = workspace
	BigPrint.note(model)
end

local function print()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local old = playerGui:FindFirstChild(LAYER)
	if old then
		old:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name = LAYER
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.DisplayOrder = 40
	g.Parent = playerGui
	local view = workspace.CurrentCamera.ViewportSize
	shown = BigPrint.show(g, Vector2.new(view.X * 0.3, view.Y * 0.6), false)
	shown.step(0.5, 0.84) -- popped, developed, at rest
	return g:FindFirstChild("Photo", true)
end

return {
	scenes = {
		{
			"BowInPicturesCard",
			function()
				h.flag("recapNextFit", true)
				pair(true)
			end,
		},
		{
			"BowInPicturesStrip",
			function()
				pair(false)
			end,
		},
		{
			"BowInPicturesSingle",
			function()
				h.flag("bowInPictures", true)
				h.flag("recapBeforeAfter", false)
				ids()
				recap(true, "BowMintDouble")
				local card = find("TileBox")
				if find("BeforeAfter") or not card then
					return -- dev's switches keep the pair on: the two scenes above cover it
				end
				bowIn(card, "the recap's portrait")
			end,
		},
		{
			"BowInPicturesPrint",
			function()
				h.flag("bowInPictures", true)
				h.hud(true)
				ids()
				-- a cat with a head piece wears the Golden bow without its fan
				washed("CleanACat_Cat_Rainbow_Dirty_Sit", "BowSkyGolden")
				local photo = print()
				local bow = bowIn(photo, "the photo's print")
				if bow.Image ~= STAND_IN then
					error("bowInPictures: the print's bow is not the Golden one without its fan")
				end
			end,
		},
		{
			"BowRoomPrint",
			function()
				h.flag("bowInPictures", true)
				h.flag("bowRoom", true)
				h.hud(true)
				ids()
				washed("CleanACat_Cat_Toadstool_Dirty_Sit", "BowSkyGolden")
				local photo = print()
				bowIn(photo, "the photo's print")
				local tile = photo:FindFirstChild("Portrait", true)
				local picture = tile:FindFirstChild("Image")
				if picture.Position.X.Scale > 0.49 or picture.Size.X.Scale > 0.921 then
					error("bowRoom: the portrait did not make room for the bow")
				end
			end,
		},
		{
			"BowInPicturesNoBow",
			function()
				h.flag("bowInPictures", true)
				h.flag("recapBeforeAfter", true)
				ids()
				recap(true, nil) -- a wash that never tied one
				noBow("a wash with no bow")
				-- the kitten wears none, whatever the note says (his card as RecapBeforeAfterSuds shows it)
				h.UI.setCoins(0)
				h.UI.showRecap({
					cat = "Suds",
					rarity = "Common",
					coins = 0,
					tip = 0,
					bonus = 0,
					stars = 3,
					isNew = false,
					full = true,
					mascot = true,
					worn = "BowMintDouble",
				})
				noBow("the kitten")
				washed("CleanACat_Cat_Marshmallow_Dirty_Sit", nil)
				print()
				noBow("a print of a cat with no bow")
			end,
		},
	},
	close = function()
		if shown then
			shown.destroy()
			shown = nil
		end
		if model then
			model:Destroy()
			model = nil
		end
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local layer = playerGui and playerGui:FindFirstChild(LAYER)
		if layer then
			layer:Destroy()
		end
		if kept then
			for _, key in KEYS do
				Portraits.IMAGES[key] = kept[key]
			end
			kept = nil
		end
	end,
}
