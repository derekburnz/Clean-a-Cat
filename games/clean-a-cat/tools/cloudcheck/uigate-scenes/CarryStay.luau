--!nocheck
-- CarryStay (switch carryStay, issue 4701): the real CarryStayController with a player in the walk-in spa. Each scene
-- fails (a script error, which the gate counts) on a miss.
--   CarryStay      with a cat in the arms, at the front door: both walls are solid, the glass doors stay shut for this
--                  player, the short line shows and the floor arrow leads to the tub
--   CarryStayFree  nothing holds a player with no cat, a cat that never came to the arms, a visitor in another spa, no
--                  walk-in spa, or the switch off; the walls go with the cat
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Rules = h.UIShim.require(SHARED .. "CarryStayRules")
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local SpaLayout = h.UIShim.require(SHARED .. "SpaLayout")
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local GlassDoors = h.UIShim.require(CLIENT .. "Effects.GlassDoors")
local Stay = h.UIShim.require(CLIENT .. "Controllers.CarryStayController")
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local SLOT = 1
local held = true -- what CarryController.holding answers
local kept = nil

local function stand(slot, x, z)
	kept.root.CFrame = SpaLayout.slotFrame(slot) * CFrame.new(x, 3.5, z)
	Stay.check()
	h.UIShim.advance(0.2)
end

local function walls()
	local folder = workspace:FindFirstChild(Stay.FOLDER)
	local solid = 0
	for _, part in if folder then folder:GetChildren() else {} do
		if part.CanCollide then
			solid += 1
		end
	end
	return solid
end

local function finish()
	if kept == nil then
		return
	end
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
	Stay.check()
	h.flag(Rules.FLAG, false)
	player.Character = kept.character
	kept.model:Destroy()
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, kept.slot)
	player:SetAttribute(CarryRules.ATTRIBUTE, kept.carry)
	RS:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, kept.placed)
	RS:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, kept.inside)
	kept = nil
end

local function start()
	finish()
	h.hud(true)
	for _, name in
		{
			"toastCards",
			"toastMiddle",
			"toastTop",
			"toastPlain",
			"trailLine",
			"goalArrow",
			"goalSlim",
		}
	do
		h.flag(name, true)
	end
	h.flag(Rules.FLAG, true)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = model
	model.Parent = workspace
	kept = {
		model = model,
		root = root,
		character = player.Character,
		slot = player:GetAttribute(SpaLayout.SLOT_ATTRIBUTE),
		placed = RS:GetAttribute(SpaLayout.PLACED_ATTRIBUTE),
		inside = RS:GetAttribute(SpaLayout.INSIDE_ATTRIBUTE),
		carry = player:GetAttribute(CarryRules.ATTRIBUTE),
	}
	player.Character = model
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, SLOT)
	RS:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, true)
	RS:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, true)
	held = true
	Stay.Init({
		CarryController = {
			holding = function()
				return held
			end,
			tubPoint = function()
				return if held then SpaLayout.tubSpot(player).Position else nil
			end,
		},
	})
	player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
end

local function free(what)
	if walls() > 0 then
		error(`carryStay: {what}: a wall holds the player`, 0)
	end
	if player:GetAttribute(GlassDoors.SHUT_ATTRIBUTE) ~= nil then
		error(`carryStay: {what}: the glass doors stay shut for the player`, 0)
	end
end

local function caught(what)
	if walls() ~= 2 or player:GetAttribute(GlassDoors.SHUT_ATTRIBUTE) ~= true then
		error(`carryStay: {what}: the player is not kept in`, 0)
	end
end

return {
	scenes = {
		{
			"CarryStay",
			function()
				start()
				stand(SLOT, 5, 10)
				caught("by the tub with a cat")
				if FloorTrail.target() ~= nil then
					error("carryStay: the arrow shows away from the door", 0)
				end
				stand(SLOT, Rules.FRONT_DOOR_X, Rules.FRONT + 0.6)
				caught("at the front door with a cat")
				local label = player.PlayerGui:FindFirstChild("Toast", true)
				if not (label and label.Visible) then
					error("carryStay: no line at the door", 0)
				end
				local to = FloorTrail.target()
				if to == nil or (to - SpaLayout.tubSpot(player).Position).Magnitude > 0.5 then
					error("carryStay: no arrow to the tub at the door", 0)
				end
			end,
		},
		{
			"CarryStayFree",
			function()
				start()
				local x, z = Rules.FRONT_DOOR_X, 0
				stand(SLOT, x, z)
				caught("inside with a cat")
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				stand(SLOT, x, z)
				free("the cat is gone")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
				stand(SLOT, x, z)
				free("the cat is on the counter")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				held = false
				stand(SLOT, x, z)
				free("no cat came to the arms")
				held = true
				stand(SLOT + 1, x, z)
				free("in another player's spa")
				RS:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, false)
				stand(SLOT, x, z)
				free("not the walk-in spa")
				RS:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, true)
				stand(SLOT, x, z)
				caught("back inside with a cat")
				-- set straight: at the dev sizes h.flag keeps a pinned switch on
				local name = LiveFlags.ATTRIBUTE_PREFIX .. Rules.FLAG
				RS:SetAttribute(name, false)
				stand(SLOT, x, z)
				RS:SetAttribute(name, true)
				free("the switch is off")
				if FloorTrail.target() ~= nil then
					error("carryStay: an arrow is left behind", 0)
				end
			end,
		},
	},
	close = finish,
}
