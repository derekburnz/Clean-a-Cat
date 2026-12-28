--!strict
-- AskGoes: takes down an ask in Suds's bubble that the player leaves alone (switch askGoes, issue 4875, AskGoesRules).
--
--   AskGoes.start(covered)   call right after the ask's bubble shows; covered() is true while a recap card or the dim
--                            step lies over it (UI.bubbleBlocked). The card then goes through SudsBubble.hide, so its gone
--                            callback runs as for any card that goes by itself (closed = false: not a no)
--
-- The clock belongs to that one bubble: it ends when the card goes for any other reason. With the switch off as the
-- card shows nothing runs, and turned off while a card is up, the card stays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AskGoesRules = require(Shared:WaitForChild("AskGoesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local SudsBubble = require(script.Parent:WaitForChild("SudsBubble"))

local AskGoes = {}

function AskGoes.start(covered: () -> boolean)
	local bubble = SudsBubble.current()
	if bubble == nil or not LiveFlags.isOn(AskGoesRules.FLAG) then
		return
	end
	task.spawn(function()
		local seen = 0
		while true do
			local dt = task.wait(AskGoesRules.EVERY)
			if SudsBubble.current() ~= bubble or not LiveFlags.isOn(AskGoesRules.FLAG) then
				return
			end
			seen = AskGoesRules.count(seen, dt, SudsBubble.inSight(), covered())
			if AskGoesRules.over(seen) then
				SudsBubble.hide()
				return
			end
		end
	end)
end

return AskGoes
