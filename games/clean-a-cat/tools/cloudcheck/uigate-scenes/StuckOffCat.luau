--!nocheck
-- StuckOffCat (issue 5183, switch stuckOffCat): the idle hint's card on a wash quest, with a cat waiting at the counter
-- and Take under it, the cat at many places on the screen as the camera may have it.
--   StuckOffCat  the card meets neither the cat nor Take nor another button or words of the HUD, holds still while the
--                cat breathes, and is not simply gone. Left with the cat in the middle for the picture
-- It fails (a script error, which the gate counts) on a miss.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local ArrowRoom = h.UIShim.require(CLIENT .. "UI.ArrowRoom")
local StuckPointer = h.UIShim.require(CLIENT .. "UI.StuckPointer")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local StuckRules = h.UIShim.require(SHARED .. "StuckRules")
local player = game:GetService("Players").LocalPlayer

local CAT = Vector3.new(2, 2.6, 2) -- studs: a counter cat's box
local AWAY = 14 -- studs from the camera, as standing at the counter
local SHOWN = 0.75 -- of the cat's places, the least where the card must have found room
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local model = nil

local function put(x, y)
	model.Body.CFrame = CFrame.new(x, y, -AWAY)
end

-- the cat's box on the screen, and Take under it as CarryController puts it
local function onScreen()
	local camera = workspace.CurrentCamera
	local min, max = Vector2.one * math.huge, Vector2.one * -math.huge
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local at = model.Body.Position + CAT * Vector3.new(x, y, z)
				local seen = camera:WorldToScreenPoint(at)
				min = Vector2.new(math.min(min.X, seen.X), math.min(min.Y, seen.Y))
				max = Vector2.new(math.max(max.X, seen.X), math.max(max.Y, seen.Y))
			end
		end
	end
	local under = camera:WorldToScreenPoint(model.Body.Position - Vector3.yAxis * CAT.Y / 2)
	h.UI.setTake(true, Enum.KeyCode.E, Enum.KeyCode.ButtonX, Vector2.new(under.X, under.Y), true)
	return { min = min, max = max }
end

local function meets(card, zone)
	local min, max = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	return math.min(max.X, zone.max.X) - math.max(min.X, zone.min.X) > 0.5
		and math.min(max.Y, zone.max.Y) - math.max(min.Y, zone.min.Y) > 0.5
end

return {
	scenes = {
		{
			"StuckOffCat",
			function()
				h.UIShim.setProjecting(true)
				h.allButtons(true)
				for _, name in
					{
						"hudQuick",
						"takeButton",
						"takeNear",
						"stuckPointer",
						"stuckClear",
						StuckRules.CAT_FLAG,
					}
				do
					h.flag(name, true)
				end
				h.hud(true)
				h.UI.closeAll()
				h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 1, 0, false, 3))
				local camera = workspace.CurrentCamera
				camera.FieldOfView = 70
				camera.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1))
				model = Instance.new("Model")
				local body = Instance.new("Part")
				body.Name = "Body"
				body.Size = CAT
				body.Parent = model
				model.PrimaryPart = body
				model.Parent = workspace
				StuckPointer.build(player:WaitForChild("PlayerGui"), function() end)
				h.UIShim.advance(1)
				local card = player.PlayerGui.StuckPointer:FindFirstChild("Card")
				local screen = player.PlayerGui.StuckPointer.AbsoluteSize
				local misses, looks, shown = {}, 0, 0
				local function look(x, y)
					put(x, y)
					onScreen()
					h.UIShim.advance(0.6) -- Take eases to its place
					local zone = onScreen()
					h.UIShim.advance(ArrowRoom.EVERY + 0.1)
					looks += 1
					if card.AbsolutePosition.X + card.AbsoluteSize.X <= 0 then
						return
					end
					shown += 1
					local at = card.AbsolutePosition
					if at.X < 0 or at.Y < 0 or at.X + card.AbsoluteSize.X > screen.X + 100 then
						table.insert(misses, `the card is off the screen, the cat at {x}, {y}`)
					end
					if meets(card, zone) then
						table.insert(misses, `the card is on the cat at {x}, {y}`)
					end
					for _, piece in ArrowRoom.hud() do
						if meets(card, piece) then
							table.insert(
								misses,
								`the card is on the HUD at {piece.min}, the cat at {x}, {y}`
							)
						end
					end
					put(x, y + 0.05) -- it breathes
					h.UIShim.advance(ArrowRoom.EVERY + 0.1)
					if (card.AbsolutePosition - at).Magnitude > 0.5 then
						table.insert(misses, `the card hops as the cat at {x}, {y} breathes`)
					end
				end
				StuckPointer.show(
					nil,
					{ text = "Wash 2 cats", picture = "Helpers" },
					TO_DO,
					function()
						return model
					end
				)
				for _, x in { -6, -3, 3, 6, 0 } do
					for _, y in { 3, -3, 0 } do
						look(x, y)
					end
				end
				if shown < looks * SHOWN then
					table.insert(
						misses,
						`the card shows at only {shown} of {looks} places of the cat`
					)
				end
				if #misses > 0 then
					error("stuckOffCat: " .. table.concat(misses, "; ", 1, math.min(#misses, 8)), 0)
				end
			end,
		},
	},
	close = function()
		if model == nil then
			return
		end
		StuckPointer.hide()
		h.UI.setTake(false)
		h.UI.setGuide(nil)
		model:Destroy()
		model = nil
		h.UIShim.setProjecting(false)
	end,
}
