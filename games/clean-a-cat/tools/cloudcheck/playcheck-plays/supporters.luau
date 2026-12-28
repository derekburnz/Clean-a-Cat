--!nocheck
-- supporters (issue 4712, switch supporterAmounts): the Top Supporters board while people play. A purchase must move the
-- board for everyone in the server at once, with each row's total and user id, count once when Roblox sends its receipt
-- twice, and reach the store for the other servers; a player's own total goes to them alone; and nothing of a player
-- who hides is sent, also after they leave while the store still holds their entry.
local Play = {
	issue = 4712,
	about = "a purchase moves the Top Supporters board for everyone, once, and a hidden player stays hidden",
	seconds = 17,
	selftest = {
		{ off = { "supporterAmounts" }, want = { "the board did not move at a purchase" } },
	},
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
	Server.boards()
end

function Play.run()
	local Rules, Products = shared("SupporterRules"), shared("Products")
	local store = Server.store("ordered " .. Rules.STORE)
	store["900"], store["703"] = 150, 500 -- 703 hid themselves; their entry is still there
	saved(701, { supporter = { spent = 100, hidden = false } })
	saved(702, {})
	saved(703, { supporter = { spent = 500, hidden = true } })
	local function rows()
		return Server.decoded(RS:GetAttribute(Rules.ATTRIBUTE)) or {}
	end
	-- the board as "id=total@place id=total@place"
	local function board()
		local out = {}
		for _, row in rows() do
			table.insert(out, `{row.id}={row.robux}@{row.place}`)
		end
		return table.concat(out, " ")
	end
	local function expect(kind, want)
		local got = board()
		if got ~= want then
			fail(kind, `the board says "{got}", not "{want}"`)
		end
		count("looks at the board")
	end
	local function player(name, id)
		local bot = join(name, id)
		bot.totals = {}
		bot.onEvent = function(event, x)
			if event == Rules.TOTAL_REMOTE then
				table.insert(bot.totals, x[1])
			end
		end
		return bot
	end
	local function buy(bot, spent, purchase)
		local answer = game:GetService("MarketplaceService").ProcessReceipt({
			ProductId = Products.id("ThankYou"),
			PlayerId = bot.player.UserId,
			PurchaseId = purchase,
			CurrencyType = Enum.CurrencyType.Robux,
			CurrencySpent = spent,
		})
		if answer ~= Enum.ProductPurchaseDecision.PurchaseGranted then
			fail("a purchase was not granted", bot.name, answer)
		end
		count("purchases")
		task.wait(0.5)
	end
	local ann, hid, bea = player("Ann", 701), player("Hid", 703), player("Bea", 702)
	task.wait(Rules.READ_SECONDS + 5)
	expect("a hidden player or a wrong total", "900=150@1 701=100@2")
	buy(bea, 120, "buy-1")
	expect("the board did not move at a purchase", "900=150@1 702=120@2 701=100@3")
	buy(bea, 120, "buy-1")
	expect("a receipt sent twice counted twice", "900=150@1 702=120@2 701=100@3")
	buy(ann, 60, "buy-2")
	expect("the order did not change", "701=160@1 900=150@2 702=120@3")
	if ann:attr(Rules.PLACE_ATTRIBUTE) ~= 1 or bea:attr(Rules.PLACE_ATTRIBUTE) ~= 3 then
		fail(
			"an own place is wrong",
			ann:attr(Rules.PLACE_ATTRIBUTE),
			bea:attr(Rules.PLACE_ATTRIBUTE)
		)
	end
	if ann.totals[#ann.totals] ~= 160 or bea.totals[#bea.totals] ~= 120 or #hid.totals ~= 0 then
		fail("an own total is wrong or went to someone else", #ann.totals, #bea.totals, #hid.totals)
	end
	task.wait(Rules.URGENT_SECONDS + 4)
	if store["701"] ~= 160 or store["702"] ~= 120 or store["703"] ~= nil then
		fail(
			"the store does not hold what other servers read",
			store["701"],
			store["702"],
			store["703"]
		)
	end
	bea:up("RequestSupporterHide", true)
	expect("a hide did not take the row away", "701=160@1 900=150@2")
	bea:leave()
	task.wait(1)
	store["702"] = 120 -- a read soon after can still hold what was taken out
	task.wait(Rules.READ_SECONDS + 5)
	expect("a hidden player who left came back", "701=160@1 900=150@2")
	ann:leave()
	task.wait(1)
	local cy = player("Cy", 704)
	expect("a buyer who left fell back", "701=160@1 900=150@2")
	cy:leave()
	hid:leave()
	atLeast("purchases", 3)
	atLeast("looks at the board", 7)
end

return Play
