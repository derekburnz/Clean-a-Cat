--!strict
-- EquipPointController (switch bestPoint, issue 4168; Derek 2026-12-23: "also add a context tutorial after they
-- finish up with opening crates to just point at equip best next time they open pet menu"): the yellow arrow
-- (UI/GuideArrow) beside the Pets window's Equip Best button, for a player who has pets to put on and has never
-- pressed it. EquipPointRules says when; this reads the facts and holds the arrow.
--   * It takes the arrow only while no other caller has it and gives it back the moment its own reason ends (the
--     window shuts, the Looks tab shows, the Fuse all confirm opens, the best pets are on). It never moves or clears
--     an arrow that is not its own, so the tutorial's and a goal's arrows come first.
--   * The arrow's place and turn are UI/ArrowRoom's (switch arrowClear): one arrow at a time, clear of buttons and
--     words, never on a paid one.
--   * A press on Equip Best tells the server (ReportBubbleSeen with EquipPointRules.MARK), which keeps it in the save
--     like a shown bubble, so it never shows again.
-- Nothing opens by itself and nothing is pressed for the player. With the switch off: no arrow and nothing sent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local EquipPointRules = require(Shared:WaitForChild("EquipPointRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local UI = require(Client:WaitForChild("UI"))

local EquipPointController = {}

local CHECK_SECONDS = 0.2

local mine: GuiObject? = nil -- the button the arrow points at for us, while the arrow is ours
local pressed = false

-- Looks at the facts once and moves the arrow to match. Also the UI gate's way to play a moment (its scenes call it).
function EquipPointController.check()
	local on = LiveFlags.isOn(EquipPointRules.FLAG)
	if mine == nil and not on then
		return -- switch off: no work
	end
	local pointed = Arrow.pointed()
	if mine ~= nil and pointed ~= mine then
		mine = nil -- another caller moved or cleared the arrow: it is theirs now
	end
	local seen = BubbleRules.unpack(Players.LocalPlayer:GetAttribute(BubbleRules.ATTRIBUTE))
	local want: GuiObject? = nil
	if on and EquipPointRules.owed(seen, pressed) then
		local button, crates = UI.petsBestTarget()
		local due = EquipPointRules.due({
			on = on,
			seen = seen,
			pressed = pressed,
			hints = Hints.shown(),
			crates = crates,
			target = button ~= nil,
			free = pointed == nil or pointed == mine,
		})
		want = if due then button else nil
	end
	if want == mine then
		return
	end
	if mine ~= nil or (want ~= nil and pointed == nil) then
		Arrow.point(want, "best", {
			can = function(): boolean
				return UI.petsBestTarget() ~= nil
			end,
			done = function(): boolean
				local marks = Players.LocalPlayer:GetAttribute(BubbleRules.ATTRIBUTE)
				return not EquipPointRules.owed(BubbleRules.unpack(marks), pressed)
			end,
		})
		mine = want
	end
end

-- Listens for the Equip Best press: the first one with the mark still owed saves it and ends the arrow. Once only;
-- Start calls it, and so does the UI gate, which runs no check loop of its own.
local wired = false
function EquipPointController.wire()
	if wired then
		return
	end
	wired = true
	UI.onPetEquipBest(function(_moves: { { id: number, slot: string } })
		if not LiveFlags.isOn(EquipPointRules.FLAG) then
			return
		end
		local seen = BubbleRules.unpack(Players.LocalPlayer:GetAttribute(BubbleRules.ATTRIBUTE))
		if not EquipPointRules.owed(seen, pressed) then
			return
		end
		pressed = true
		EquipPointController.check() -- the arrow goes at the press, before anything that could wait
		Remotes.event("ReportBubbleSeen"):FireServer(EquipPointRules.MARK)
	end)
end

-- For the UI gate: forgets this session's press, so each scene starts as a fresh join.
function EquipPointController.forget()
	pressed = false
	EquipPointController.check()
end

function EquipPointController.Init(_controllers: { [string]: any }) end

function EquipPointController.Start()
	EquipPointController.wire()
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			EquipPointController.check()
		end
	end)
end

return EquipPointController
