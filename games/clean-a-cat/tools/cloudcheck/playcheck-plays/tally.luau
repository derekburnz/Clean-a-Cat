--!nocheck
-- tally (issue 4826, switch eventTally): players come, look at the Shop and leave, two while the store is down and one as
-- the server closes. Our own store must hold each of those events once, with the device, and nothing about who it was.
-- And (issue 5386) the coin pass row seen on a recap is there once, and a made up pass or place is not.
-- And (issue 5154) one closes a buy prompt from the Shop and buys at another: each step is in the store once, by place.
local Play = {
	issue = 4826,
	about = "our own store counts every custom event it should, once, with no player in it",
	seconds = 3,
	warnings = { "[EventTallyService] counts not written" },
	selftest = {
		{ off = { "eventTally" }, want = { "our store and what was sent differ" } },
		{ off = { "momentOffer" }, want = { "the coin pass row seen on a recap is not in our store once" } },
	},
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its passes have ids
end

function Play.run()
	local Rules, Passes = shared("EventTallyRules"), shared("Passes")
	local Market = game:GetService("MarketplaceService")
	local store = Server.store(Rules.STORE)
	task.wait(2)
	Server.telemetry = {}
	table.clear(store)

	local function visit(n, stay)
		local bot = join("Guest" .. n, 700 + n)
		bot:up("ReportStep", "loaded", "tablet")
		task.wait(3)
		bot:up("ReportShop", "tab", "Featured")
		bot:up("ReportShop", "tab", "Codes")
		task.wait(stay)
		return bot
	end
	local function check(when)
		local sent, held = {}, {}
		for _, entry in Server.telemetry do
			local fields = entry.fields or {}
			local words = { fields.CustomField01, fields.CustomField02, fields.CustomField03 }
			local row = Rules.row(entry.name, words, "tablet")
			if row then
				sent[row] = (sent[row] or 0) + 1
				count("events")
			end
		end
		for hour, entry in store do
			if not string.match(hour, "^%d%d%d%d%-%d%d%-%d%dT%d%d$") then
				fail("an entry has a strange key", hour)
			end
			for row, n in entry.counts do
				held[row] = (held[row] or 0) + n
				if string.find(row, "Guest") or string.find(row, "70%d") then
					fail("a player is in our store", row)
				end
			end
		end
		for row, n in sent do
			if held[row] ~= n then
				fail("our store and what was sent differ", when, row, `sent {n}, held {held[row] or 0}`)
			end
		end
		for row, n in held do
			if sent[row] == nil then
				fail("our store and what was sent differ", when, row, `sent 0, held {n}`)
			end
		end
	end

	local function ask(bot, key, bought)
		bot:up("RequestPass", key)
		task.wait(1)
		UIShim.fire(UIShim.eventOf(Market, "PromptGamePassPurchaseFinished"), bot.player, Passes.id(key), bought)
		task.wait(1)
	end

	local buyer = visit(1, 5)
	buyer:up("ReportShop", "tap", "DoubleCoins", "buy")
	ask(buyer, "DoubleCoins", false)
	buyer:up("ReportShop", "hidden")
	buyer:up("ReportShop", "done")
	task.wait(1)
	ask(buyer, "Lou", true)
	buyer:up("ReportShop", "offer", "DoubleCoins", "recap")
	buyer:up("ReportShop", "offer", "Lou", "recap")
	buyer:up("ReportShop", "offer", "DoubleCoins", "nowhere")
	buyer:up("ReportShop", "offer", 5)
	buyer:leave(false)
	visit(2, 70):leave(true)
	setmetatable(store, {
		__newindex = function()
			error("the store is down")
		end,
	})
	task.wait(Rules.FLUSH_SECONDS + 5)
	if next(store) ~= nil then
		fail("the check did too little", "the store took a write while down")
	end
	setmetatable(store, nil)
	task.wait(Rules.FLUSH_SECONDS + 5)
	check("after the store was down for a while")
	local buys = {}
	for _, entry in store do
		for row, n in entry.counts do
			if string.match(row, "^purchase_step|") then
				buys[row] = (buys[row] or 0) + n
			end
		end
	end
	for _, words in { "DoubleCoins|prompt|shop", "DoubleCoins|cancelled|shop", "Lou|prompt|other", "Lou|granted|other" } do
		local row = `purchase_step|{words}|`
		if buys[row] ~= 1 then
			fail("a buy prompt is not in our store once", row, `held {buys[row] or 0}`)
		end
		buys[row] = nil
	end
	for row, n in buys do
		fail("a buy prompt nobody opened is in our store", row, `held {n}`)
	end

	local rows = {}
	for _, entry in store do
		for row, n in entry.counts do
			if string.match(row, "^offer_shown|") then
				table.insert(rows, `{row} {n}`)
			end
		end
	end
	if table.concat(rows, ", ") ~= "offer_shown|DoubleCoins|recap|| 1" then
		fail("the coin pass row seen on a recap is not in our store once", table.concat(rows, ", "))
	end

	local last = visit(3, 5)
	last:leave(false)
	Server.close("EventTallyService") -- the last player left, so the server closes with counts not yet written
	check("after the server closed")
	for _, name in { "session_end", "leave_where", "quit_point", "quit_when", "shop_visit", "shop_tab", "step_time" } do
		local found = false
		for _, entry in Server.telemetry do
			found = found or entry.name == name
		end
		if not found then
			fail("the check did too little", name)
		end
	end
	atLeast("events", 12)
end

return Play
