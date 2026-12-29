--!nocheck
-- TripFull (issue 5195, switch tripFull): with both crews out a tap on an expedition card says "Full" on that card and
-- the pick pets page stays shut (TripFullTap, also with one of the crews back); with a crew free the page opens as
-- before (TripFullFree); a page that is open when the last crew leaves goes back to the board (TripFullLate). Each fails
-- with the switch off, but for TripFullFree.
local h = ...

local UIShim = h.UIShim

local function crew(key, id, left)
	local t = os.time()
	return { key = key, pets = { id }, startAt = t - 700, endsAt = t + left }
end

local function set(crews)
	h.UI.setExpeditions(
		{
			open = true,
			wins = { easy = 3, medium = 1 },
			crews = crews,
			now = os.time(),
			nextBow = "Silk",
		},
		0,
		{
			{ id = 1, kind = "Clover", star = 1 },
			{ id = 2, kind = "Ghost", star = 1 },
			{ id = 3, kind = "Dragon", star = 1 },
		}
	)
end

local function tap(name)
	local target = h.UI.windowFrame("Expeditions"):FindFirstChild(name, true)
	assert(target, "TripFull scene: no " .. name)
	UIShim.fire(UIShim.eventOf(target, "Activated"))
end

local function open(crews)
	for _, flag in
		{ "catHotel", "expansionDoor", "hotelExpeditions", "expeditionBoard", "tripFull" }
	do
		h.flag(flag, true)
	end
	set(crews)
	h.UI.open("Expeditions")
	-- past a result card another file's scene left up (every scene shares one client)
	for _ = 1, 4 do
		if h.UI.expeditionLook() ~= "result" then
			break
		end
		tap("Done")
	end
end

local function page(want)
	local got = h.UI.expeditionLook()
	assert(got == want, `TripFull scene: the {got} page shows, not the {want}`)
end

local function saysFull(name)
	local card = h.UI.windowFrame("Expeditions"):FindFirstChild(name, true)
	local cover = card:FindFirstChild("Full")
	return cover ~= nil and cover.Word.Text == "Full"
end

return {
	scenes = {
		{
			"TripFullTap",
			function()
				open({ ["1"] = crew("medium", 1, 900), ["2"] = crew("easy", 2, -100) })
				assert(not saysFull("Tripmedium"), "TripFull scene: Full shows before a tap")
				tap("Tripmedium")
				page("board")
				assert(saysFull("Tripmedium"), "TripFull scene: the tapped card does not say Full")
				assert(not saysFull("Tripeasy"), "TripFull scene: a card nobody tapped says Full")
				-- it goes by itself, and the gate looks 2.5 s in: tapped again so it is up then
				task.delay(1.7, function()
					assert(not saysFull("Tripmedium"), "TripFull scene: Full stays up")
					tap("Tripmedium")
				end)
			end,
		},
		{
			"TripFullFree",
			function()
				open({ ["1"] = crew("medium", 1, 900) })
				tap("Tripeasy")
				page("crew")
			end,
		},
		{
			"TripFullLate",
			function()
				open({ ["1"] = crew("medium", 1, 900) })
				tap("Tripeasy")
				page("crew")
				set({ ["1"] = crew("medium", 1, 900), ["2"] = crew("easy", 2, 600) })
				page("board")
			end,
		},
	},
}
