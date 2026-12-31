--!nocheck
-- recapShampoo (issue 5416): the first pack of Bubble Shampoo asked for from the result card. It costs 10 coins once, also
-- on fast taps, is on at once and ends the quest, and the count says where it was bought, in a word we know.
local Play = {
	issue = 5416,
	about = "Bubble Shampoo bought from the result card",
	seconds = 2,
	selftest = {
		{ off = { "shampooOn" }, want = { "the pack from the card: the quest" } },
	},
}

function Play.run()
	local GuideRules = shared("GuideRules")
	local place = {}
	for index, step in GuideRules.TEN do
		place[step.id] = GuideRules.TEN_BASE + index
	end
	local bought = {}
	services.Telemetry.onEvent(function(player, name, _, fields)
		if name == "supply_bought" then
			bought[player] = (bought[player] or "") .. table.concat(fields, " ") .. ","
		end
	end)
	local function expect(what, got, want)
		if got ~= want then
			fail("the pack from the card", what, `{got}, not {want}`)
		end
		count("looks")
	end
	local SHAMPOO = SupplyRules.SHAMPOO
	for index, said in { "recap", "Someone" } do
		saved(5416 + index, {
			guide = { at = place.shampooUse, count = 0 },
			coins = 85,
			workers = { Jo = { mode = "first", level = 1, hiredAt = os.time() - 600 } },
		})
		local bot = join("Card" .. index, 5416 + index)
		local save = bot:save()
		local coins = save.coins
		bot:up("RequestBuySupply", SHAMPOO, said)
		Server.send(bot.player, "RequestBuySupply", SHAMPOO, said) -- a second fast tap
		expect("coins spent", coins - save.coins, 10)
		expect("on at once", bot:attr(SupplyRules.READY_ATTRIBUTE), SHAMPOO)
		task.wait(3)
		expect("the quest", bot:attr("GuideAt"), place.secondTub)
		expect("the count", bought[bot.player], `{SHAMPOO} {if index == 1 then "recap" else "window"},`)
		bot:leave()
	end
	atLeast("looks", 8)
end

return Play
