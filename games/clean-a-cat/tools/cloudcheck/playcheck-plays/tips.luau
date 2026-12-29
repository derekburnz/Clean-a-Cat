--!nocheck
-- tips (issue 5194, switch tipsOffer): the "Turn off tips?" card is due from the fifth hand wash and once a save. A
-- report from a player it is not due for is not kept, tips turned off already means no offer, and the choice is saved.
local Play = {
	issue = 5194,
	about = "the offer to turn tips off comes due at five washes, once, and the choice is kept",
	seconds = 3,
	selftest = {
		{ off = { "tipsOffer" }, want = { "not due at five washes" } },
	},
}

function Play.run()
	local Rules, SettingsRules = shared("TipsOfferRules"), shared("SettingsRules")
	local function due(bot)
		return bot.player:GetAttribute(Rules.ATTRIBUTE) == true
	end
	local function washes(n)
		return { all = { washes = n }, wk = {}, week = 0 }
	end

	saved(721, { profile = washes(4) })
	local ann = join("Ann", 721)
	task.wait(3)
	if due(ann) then
		fail("due before five washes")
	end
	ann:up("RequestTipsOfferSeen")
	task.wait(2)
	if ann:save().asks[Rules.SAVE_KEY] then
		fail("a card that was never due is saved as shown")
	end
	ann:save().profile.all.washes = 5
	task.wait(2)
	if not due(ann) then
		return fail("not due at five washes")
	end
	ann:up("RequestTipsOfferSeen")
	local settings = SettingsRules.defaults()
	settings.hints = false
	ann:up("RequestSaveSettings", settings)
	task.wait(2)
	if due(ann) then
		fail("still due after it was shown")
	end
	ann:leave()
	task.wait(5)

	ann = join("Ann", 721)
	task.wait(3)
	if due(ann) then
		fail("due again after a rejoin")
	end
	if ann:save().settings == nil or ann:save().settings.hints ~= false then
		fail("tips came back on after a rejoin")
	end
	count("offers")

	local off = SettingsRules.defaults()
	off.hints = false
	saved(722, { profile = washes(50), settings = off })
	local ben = join("Ben", 722)
	task.wait(3)
	if due(ben) then
		fail("offered to a player whose tips are off already")
	end
	atLeast("offers", 1)
end

return Play
