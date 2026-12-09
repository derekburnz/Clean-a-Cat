--!strict
-- BuilderPuff: a puff of dust where the builder comes and goes (switch builderAway, issue 2493). With the switch on
-- the server draws the builder by the board only while a build or upgrade runs or waits (BuilderAwayRules); this
-- makes his arrival and his leaving read as a moment and not a pop. Own plot only, client only and cosmetic: it
-- decides nothing. Reduced Motion: no puff.
--
-- The server redraws the plot's stations folder on every refresh, so the builder is destroyed and made again often.
-- He counts as gone only after GONE_CHECKS looks in a row without him, and a first look sets the start state with
-- no puff.
--
--   BuilderPuff.change(was, now) -> "arrive" | "leave" | nil   pure: what a change of seen state means
--   BuilderPuff.start(isOn)                                    binds once
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuilderPuff = {}

BuilderPuff.FLAG = "builderAway"
BuilderPuff.NAMES = table.freeze({ "Builder", "BuilderKitten" }) :: { string } -- StationService's names
BuilderPuff.EVERY = 0.2 -- seconds between looks
BuilderPuff.GONE_CHECKS = 2 -- looks in a row without him before he counts as gone
BuilderPuff.DUST = "roadDust"
BuilderPuff.PUFFS = 3 -- bursts round his feet

function BuilderPuff.change(was: boolean?, now: boolean): string?
	if was == nil or was == now then
		return nil
	end
	return if now then "arrive" else "leave"
end

local bound = false

function BuilderPuff.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local Effects = require(script.Parent) :: any

	local function find(): Model?
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
		if folder == nil then
			return nil
		end
		for _, name in BuilderPuff.NAMES do
			local found = folder:FindFirstChild(name)
			if found and found:IsA("Model") then
				return found :: Model
			end
		end
		return nil
	end

	local function puff(at: Vector3)
		if Effects.reducedMotion() then
			return
		end
		for i = 1, BuilderPuff.PUFFS do
			local angle = (i / BuilderPuff.PUFFS) * math.pi * 2
			Effects.burst(BuilderPuff.DUST, at + Vector3.new(math.cos(angle), 0.3, math.sin(angle)))
		end
	end

	task.spawn(function()
		local seen: boolean? = nil
		local missed = 0
		local lastAt: Vector3? = nil
		while true do
			task.wait(BuilderPuff.EVERY)
			local builder = find()
			local here = builder ~= nil
			if here then
				missed = 0
				lastAt = (builder :: Model):GetPivot().Position
			else
				missed += 1
			end
			-- gone only after GONE_CHECKS empty looks: a redraw swaps him in a moment
			local now = here or (seen == true and missed < BuilderPuff.GONE_CHECKS)
			local what = BuilderPuff.change(seen, now)
			seen = now
			if what ~= nil and isOn() and lastAt ~= nil then
				puff(lastAt :: Vector3)
			end
		end
	end)
end

return BuilderPuff
