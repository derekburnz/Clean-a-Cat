--!nocheck
-- finale (issue 4761, switch questFinale): the end of the ten step Main Quest. A player on the last quest opens the Cat
-- Hotel: one Royal Crate comes with its pay and the final scene is due. It stays due through a rejoin until the device
-- says it began, then it never comes back, and nothing sent to the server gives a crate. A save already past the end,
-- on the ten or on an older list, gets neither.
local Play = {
	issue = 4761,
	about = "the tenth quest's pay brings one Royal Crate and the final scene, once a save and never to a finished one",
	seconds = 3,
	selftest = {
		{ off = { "finaleShow" }, want = { "the finale: the dream spa in their own PlayerGui" } },
		{ off = { "questFinale" }, want = { "the finale: a scene is due once the hotel is paid" } },
	},
}

function Play.run()
	local GuideRules, Finale = shared("GuideRules"), shared("QuestFinaleRules")
	local LAST = GuideRules.TEN_BASE + #GuideRules.TEN
	local function expect(what, got, want)
		if got ~= want then
			fail("the finale: " .. what, `{got}, not {want}`)
		end
		count("looks")
	end
	local paid = {} -- by player: whether the last quest was paid
	services.Telemetry.onEvent(function(player, name, _, fields)
		if name == "guide_done" and fields[1] == GuideRules.TEN[#GuideRules.TEN].id then
			paid[player] = (paid[player] or 0) + 1
		end
	end)
	local function crates(bot)
		return bot:save().crates[Finale.CRATE] or 0
	end
	local function built(hotel)
		local stations = everyBuild()
		stations.CatHotel = if hotel then true else nil
		return stations
	end
	local function again(bot, name, id)
		bot:leave()
		task.wait(5)
		local back = join(name, id)
		task.wait(3)
		return back
	end

	-- (finaleShow, issue 5136) the dream spa the server hands a player: only in their own PlayerGui, only while it is due
	local Show = shared("FinaleShowRules")
	local function screens(bot)
		local gui = bot.player:FindFirstChildOfClass("PlayerGui")
		if gui == nil then
			gui = Instance.new("PlayerGui")
			gui.Name = "PlayerGui"
			gui.Parent = bot.player
			task.wait(1)
		end
		return gui
	end
	local function dream(bot)
		local holder = screens(bot):FindFirstChild(Show.GUI)
		local spa = holder and holder:FindFirstChild(Show.MODEL)
		local parts = 0
		for _, item in if spa then spa:GetDescendants() else {} do
			parts += if item:IsA("BasePart") then 1 else 0
		end
		return parts > 1500 and parts == holder:GetAttribute(Show.PARTS)
	end
	local function onlyTheirs()
		for _, item in workspace:GetDescendants() do
			if item.Name == Show.MODEL then
				return false
			end
		end
		return true
	end

	-- the last quest done for real, with two helpers at work the whole time
	local function helper()
		return { mode = "first", level = 1, hiredAt = os.time() - 86400 }
	end
	saved(951, {
		guide = { at = LAST, count = 0 },
		stations = built(false),
		coins = 100000,
		crates = {},
		workers = { Jo = helper(), Sam = helper() },
	})
	local bot = join("Fay", 951)
	task.wait(3)
	local helpers = 0
	for _ in bot:save().workers do
		helpers += 1
	end
	expect("helpers at work", helpers, 2)
	expect("nothing is due before the hotel", bot:attr(Finale.ATTRIBUTE), nil)
	expect("no dream spa before it is due", dream(bot), false)
	bot:up(Finale.REMOTE)
	task.wait(1.5)
	expect("a report before it changes nothing", bot:save().questFinale, nil)
	bot:up("RequestBuild", "CatHotel")
	for _ = 1, 60 do
		if paid[bot.player] then
			break
		end
		task.wait(0.5)
	end
	task.wait(1)
	expect("the hotel's quest is paid", paid[bot.player], 1)
	expect("a scene is due once the hotel is paid", bot:attr(Finale.ATTRIBUTE), true)
	expect("one Royal Crate with it", crates(bot), Finale.CRATES)
	expect("the dream spa in their own PlayerGui", dream(bot), true)
	expect("no dream spa where others see it", onlyTheirs(), true)

	-- gone before it began: still due, the crate stays one
	bot = again(bot, "Fay", 951)
	expect("due after a rejoin", bot:attr(Finale.ATTRIBUTE), true)
	screens(bot)
	task.wait(2)
	expect("the dream spa again after a rejoin", dream(bot), true)
	expect("the crate after a rejoin", crates(bot), Finale.CRATES)
	bot:up(Finale.REMOTE, "seen")
	task.wait(1.5)
	expect("a report with something in it counts for nothing", bot:attr(Finale.ATTRIBUTE), true)
	bot:up(Finale.REMOTE) -- it began, and the player leaves in the middle of it
	task.wait(1.5)
	expect("over once it began", bot:attr(Finale.ATTRIBUTE), nil)
	expect("the dream spa stays while it plays", dream(bot), true)
	task.wait(Show.KEEP + 1)
	expect("and is taken back after it", screens(bot):FindFirstChild(Show.GUI), nil)
	bot = again(bot, "Fay", 951)
	expect("never again after a rejoin", bot:attr(Finale.ATTRIBUTE), nil)
	for _ = 1, 4 do
		bot:up(Finale.REMOTE)
		task.wait(1.2)
	end
	expect("the crate after more reports", crates(bot), Finale.CRATES)
	bot:leave()

	-- saves that finished before the switch: on the ten, and on the list before them
	local ends = {
		{ "the ten", LAST + 1 },
		{ "the old list", GuideRules.VARIETY_BASE + #GuideRules.VARIETY + 1 },
	}
	for index, case in ends do
		saved(
			952 + index,
			{ guide = { at = case[2], count = 0 }, stations = built(true), crates = {} }
		)
		local old = join("Finn" .. index, 952 + index)
		task.wait(6)
		expect(`nothing for a save past the end of {case[1]}`, old:attr(Finale.ATTRIBUTE), nil)
		expect(`no crate past the end of {case[1]}`, crates(old), 0)
		expect(`no mark past the end of {case[1]}`, old:save().questFinale, nil)
		old:leave()
		count("finished saves")
	end

	-- the hotel stood already as the last quest came: the crate and the scene come exactly when the quest pays
	saved(956, { guide = { at = LAST - 1, count = 0 }, stations = built(true), crates = {} })
	local early = join("Fern", 956)
	task.wait(8)
	expect("past the last quest with the hotel built", early:attr("GuideAt"), LAST + 1)
	expect("a crate only with the quest's pay", crates(early), if paid[early.player] then 1 else 0)
	expect(
		"a scene only with the quest's pay",
		early:attr(Finale.ATTRIBUTE),
		if paid[early.player] then true else nil
	)
	early:leave()
	atLeast("finished saves", #ends)
end

return Play
