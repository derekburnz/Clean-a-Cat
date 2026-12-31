--!nocheck
-- feedback (issue 4710, switch feedbackNoteKept; Derek 2026-12-25: "feedback choices being saved but not text"): Send
-- feedback through the real server, with Roblox's text filter answering each way it can. Text the filter allows is
-- kept, also when only a later try answers; anything else says why on the entry and in analytics; a player who leaves
-- at once, or a server that closes, loses nothing; and what was typed is never stored, counted or logged unfiltered.
local Play = {
	issue = 4710,
	about = "what a typed feedback leaves for each answer of Roblox's text filter",
	seconds = 2,
	warnings = { "[FeedbackService] typed feedback text was not kept: " },
	selftest = {
		{
			off = { "feedbackNoteKept" },
			want = { "a typed text left no trace", "a feedback of a player who left is gone" },
		},
	},
}

function Play.run()
	local Rules = shared("FeedbackRules")
	local methods, Players = UIShim.world.internals.methods, game:GetService("Players")
	local TYPED, CLEAN = "zebra stripes please", "##### stripes please"
	local answers, asked = {}, 0 -- what the filter says to each try; its last answer stands for every later one
	local function answer()
		asked += 1
		return answers[math.min(asked, #answers)]
	end
	function methods.FilterStringAsync(_, _text, userId)
		if Players:GetPlayerByUserId(userId) == nil then -- as Roblox does
			error("the player is not in this server")
		end
		task.wait(0.2)
		local said = answer()
		if said == "error" then
			error(`the filter could not take: {TYPED}`)
		end
		return {
			GetNonChatStringForBroadcastAsync = function()
				task.wait(0.1)
				if said == "late error" then
					error(`the filter could not take: {TYPED}`)
				elseif said == "empty, then fine" then -- the same result read again
					said = CLEAN
					return ""
				end
				return said
			end,
		}
	end
	local warned = {}
	local warnings = UIShim.warnings
	local store = Server.store(if game:GetService("RunService"):IsStudio() then Rules.STUDIO_STORE else Rules.STORE)
	local function entries()
		local out = {}
		for _, list in store do
			for _, entry in list do
				table.insert(out, entry)
			end
		end
		return out
	end
	local function clear()
		for key in store do
			store[key] = nil
		end
		task.wait(1) -- (countQueue) what the join itself counts goes out first
		table.clear(Server.telemetry)
	end
	local function hasTyped(value)
		if type(value) == "table" then
			for key, item in value do
				if hasTyped(key) or hasTyped(item) then
					return true
				end
			end
			return false
		end
		return type(value) == "string" and string.find(value, "zebra", 1, true) ~= nil
	end

	-- one send: what the filter says, what is typed, and what must be left of it
	local id = 800
	local function send(case)
		id += 1
		clear()
		answers, asked = case.filter, 0
		local bot = join(`P{id}`, id)
		local before = #bot.notices
		local choice = case.choice or "idea"
		Server.send(bot.player, Rules.REMOTE, choice, case.typed)
		if case.leave then
			task.wait(case.leave)
			bot:leave()
		end
		if case.close then
			Server.close("FeedbackService")
		else
			for _ = 1, 100 do
				for _, line in warnings do
					table.insert(warned, line)
				end
				task.wait(0.1)
			end
		end
		local kept = entries()
		local entry = kept[1]
		count("feedbacks sent")
		if case.none then -- (feedbackText) a tap alone keeps nothing, counts nothing and uses up no send
			if #kept ~= 0 or #Server.telemetry ~= 0 or #bot.notices ~= before then
				fail("a feedback without words was taken", case.name, `{#kept} entries`)
			elseif bot.player:GetAttribute(Rules.SENT_ATTRIBUTE) ~= nil then
				fail("a feedback without words used up a send", case.name)
			end
			bot:leave()
			return
		end
		if #kept ~= 1 then
			fail(
				if case.leave then "a feedback of a player who left is gone" else "not one entry for one send",
				case.name,
				`{#kept} entries`
			)
			return
		end
		if entry.choice ~= choice or entry.note ~= case.note then
			fail("the entry is wrong", case.name, entry.choice, entry.note)
		end
		if case.typed and entry.note == nil and entry.noteLost == nil then
			fail("a typed text left no trace", case.name)
		elseif entry.noteLost ~= case.lost then
			fail("the entry gives a wrong reason", case.name, entry.noteLost, `not {case.lost}`)
		end
		if isOn(Rules.SENDER_FLAG) and (entry.name ~= bot.name or entry.userId ~= id) then
			fail("the entry has the wrong sender", case.name)
		end
		if asked ~= case.asked then
			fail("the filter was asked a wrong number of times", case.name, asked, `not {case.asked}`)
		end
		if hasTyped(kept) or hasTyped(Server.telemetry) then
			fail("unfiltered text was stored or counted", case.name)
		end
		if not case.leave then
			local field = nil
			for _, event in Server.telemetry do
				if event.name == "feedback" then
					field = event.fields and event.fields[Enum.AnalyticsCustomFieldKeys.CustomField02.Name]
				end
			end
			local want = if case.note then "note" else case.lost or "no_note"
			if field ~= want then
				fail("analytics counts it wrong", case.name, field, `not {want}`)
			end
			if #bot.notices ~= before + 1 or bot.notices[#bot.notices] ~= Rules.THANKS then
				fail("not one thank you", case.name, #bot.notices - before)
			end
			bot:leave()
		end
	end
	for _, case in
		{
			-- the five of the issue
			{ name = "fine", typed = TYPED, filter = { CLEAN }, note = CLEAN, asked = 1 },
			{ name = "empty", typed = TYPED, filter = { "" }, lost = "empty", asked = 3 },
			{ name = "all hashes", typed = TYPED, filter = { "##### #######" }, lost = "hidden", asked = 1 },
			{ name = "an error", typed = TYPED, filter = { "error" }, lost = "error", asked = 3 },
			{ name = "nothing typed", filter = { CLEAN }, asked = 0, none = isOn(Rules.TEXT_FLAG) },
			-- a later try
			{ name = "fine at the third try", typed = TYPED, filter = { "", "error", CLEAN }, note = CLEAN, asked = 3 },
			{ name = "an error in the answer", typed = TYPED, filter = { "late error", CLEAN }, note = CLEAN, asked = 2 },
			-- the player leaves while the filter is asked, or between two tries; then the server closes
			{ name = "left at once", typed = TYPED, filter = { CLEAN }, note = CLEAN, asked = 1, leave = 0.1 },
			{ name = "left between tries", typed = TYPED, filter = { "empty, then fine" }, note = CLEAN, asked = 1, leave = 1 },
			{ name = "left after an error", typed = TYPED, filter = { "error" }, lost = "error", asked = 1, leave = 1 },
			{ name = "closed", typed = TYPED, filter = { "empty, then fine" }, note = CLEAN, asked = 1, leave = 1, close = true },
		}
	do
		send(case)
	end
	if isOn(Rules.TEXT_FLAG) then
		send({ name = "only spaces", typed = "   ", filter = { CLEAN }, none = true })
		send({ name = "words with no choice", choice = Rules.NO_CHOICE, typed = TYPED, filter = { CLEAN }, note = CLEAN, asked = 1 })
		local long = string.rep("a", Rules.TEXT_MAX)
		send({ name = "a long text", typed = long, filter = { long }, note = long, asked = 1 })
		-- three thoughts one after another: each is kept, a fourth is not
		clear()
		answers, asked = { CLEAN }, 0
		local bot = join("P899", 899)
		for _ = 1, Rules.PER_VISIT + 1 do
			Server.send(bot.player, Rules.REMOTE, "bug", TYPED)
			task.wait(1)
		end
		if #entries() ~= Rules.PER_VISIT then
			fail("feedbacks sent one after another were lost", #entries(), `not {Rules.PER_VISIT}`)
		end
		bot:leave()
	end
	if #warned == 0 then
		fail("a lost text is not in the log")
	elseif hasTyped(warned) then
		fail("unfiltered text was logged")
	end
	atLeast("feedbacks sent", 11)
end

return Play
