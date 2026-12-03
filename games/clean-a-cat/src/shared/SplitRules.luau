--!strict
-- SplitRules: split tests and the holdout (issue 1398; Growth-Agent's plan, split-test-plan-2026-12-01.md). A new
-- feature's switch goes on for everyone at once, so a change in day-1 return can't be traced to one feature. A split
-- turns one switch on for half of the players only, picked by user id, and tags their analytics with the half, so
-- the two halves can be read side by side.
--   group:   "A" (user id ending 0 to 4) or "B" (5 to 9); a player's group never changes
--   tests:   each split names the feature switch it splits, its own switch (on while it runs), the group that gets the
--            feature, and the first-session step it touches. Only one split per step runs at once: two on the same
--            step would mix their reads, so the first listed wins and a later one with the same step is ignored
--   holdout: 1 new player in 10 (user id's tens digit 0), for HOLDOUT_SECONDS from the save's creation, sees every
--            HOLDOUT_SWITCHES switch as off (switch holdout; Growth: worth it only from about 300 new players a day)
-- Only how a feature looks or plays is ever split, never a price or odds (rules 9 and 10 are the same in both
-- halves). Pure, so tests/specs/SplitRules.spec.luau covers it. On a client, SplitController hands answer() to
-- LiveFlags.setOverride; the server sets the attributes (SplitService) and tags the funnel.

local SplitRules = {}

SplitRules.FLAG = "splitTests" -- the master switch: with it off, no split or holdout changes anything
SplitRules.HOLDOUT_FLAG = "holdout"
SplitRules.GROUP_ATTRIBUTE = "SplitGroup" -- Player attribute: "A" or "B", set while splitTests is on
SplitRules.HOLDOUT_ATTRIBUTE = "Holdout" -- Player attribute: true while this player is held out
SplitRules.TAG_ATTRIBUTE = "SplitTag" -- Player attribute: tag(), the analytics field ("A", "B" or "H"); nil while off
SplitRules.HOLDOUT_SECONDS = 7 * 86400

export type Test = {
	name: string, -- the analytics name, short
	flag: string, -- the feature switch it splits
	switch: string, -- the test's own switch: the split runs while it is on
	onIn: string, -- the group that gets the feature ("A" or "B")
	step: string, -- the first-session step it touches; one running split per step
}

-- Growth's three bets, in its order. Each test's switch is off by default.
SplitRules.TESTS = table.freeze({
	table.freeze({
		name = "starter_look",
		flag = "starterStrip",
		switch = "splitStarterLook",
		onIn = "B",
		step = "starter_ad",
	}) :: Test,
	table.freeze({
		name = "starter_clock",
		flag = "starterNoClock",
		switch = "splitStarterClock",
		onIn = "B",
		step = "starter_ad",
	}) :: Test,
	table.freeze({
		name = "show_how",
		flag = "washShowHow",
		switch = "splitShowHow",
		onIn = "B",
		step = "first_wash",
	}) :: Test,
}) :: { Test }

-- The first-session switches a held-out player sees as off. Growth fills this list when the holdout is worth
-- running; empty, the holdout changes nothing.
SplitRules.HOLDOUT_SWITCHES = table.freeze({}) :: { string }

-- A player's group from their user id: "A" for a last digit 0 to 4, "B" for 5 to 9.
function SplitRules.group(userId: number): string
	return if math.abs(userId) % 10 <= 4 then "A" else "B"
end

-- Whether a player is in the holdout now: user id's tens digit 0, and their save is younger than HOLDOUT_SECONDS.
function SplitRules.inHoldout(userId: number, createdAt: number, now: number): boolean
	return (math.abs(userId) // 10) % 10 == 0 and now - createdAt < SplitRules.HOLDOUT_SECONDS
end

-- The splits running now (their switches on), at most one per step, in TESTS order.
function SplitRules.running(isOn: (key: string) -> boolean): { Test }
	local out: { Test } = {}
	local taken: { [string]: boolean } = {}
	if not isOn(SplitRules.FLAG) then
		return out
	end
	for _, test in SplitRules.TESTS do
		if isOn(test.switch) and not taken[test.step] then
			taken[test.step] = true
			table.insert(out, test)
		end
	end
	return out
end

-- Switch `key` for one player, given the store's answer `on`: off for a held-out player on a HOLDOUT_SWITCHES
-- switch, and in a running split on only for the split's group. A switch the store has off stays off: a split never
-- turns on a feature that is off for everyone. `isOn` reads the store's answers (LiveFlags.isOnForAll).
function SplitRules.answer(
	key: string,
	on: boolean,
	group: string,
	heldOut: boolean,
	isOn: (key: string) -> boolean
): boolean
	if not on or not isOn(SplitRules.FLAG) then
		return on
	end
	if
		heldOut
		and isOn(SplitRules.HOLDOUT_FLAG)
		and table.find(SplitRules.HOLDOUT_SWITCHES, key)
	then
		return false
	end
	for _, test in SplitRules.running(isOn) do
		if test.flag == key then
			return group == test.onIn
		end
	end
	return on
end

-- The analytics tag for a player: "H" when held out, else their group; nil while splitTests is off.
function SplitRules.tag(group: string?, heldOut: boolean, isOn: (key: string) -> boolean): string?
	if not isOn(SplitRules.FLAG) or group == nil then
		return nil
	end
	return if heldOut and isOn(SplitRules.HOLDOUT_FLAG) then "H" else group
end

return table.freeze(SplitRules)
