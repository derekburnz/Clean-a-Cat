--!strict
-- FriendWashRules: helping a friend's spa (switch friendWash, issue 2059). A player standing at a Roblox friend's
-- wash tub may help: a hold on the tub's prompt starts a friend wash of the first waiting customer the friend's
-- helpers may take (never a special visitor or the friend's own pick). The helper stays by the tub while a paw over
-- it fills; walking away stops it and nothing is paid. When it fills, the customer leaves with a clean cat, the
-- friend gets the wash's coins as usual, and the helper gets the same coins, plus EARN.friendWash Winter Bells while
-- the Christmas event runs. A helper may finish DAY_CAP friend washes a day (their own calendar day,
-- SaveSchema.day); strangers never, and never at a spa closed to visitors.
-- Pure, so tests/specs/FriendWashRules.spec.luau covers it; FriendWashService and FriendWashController use it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local DirtRules = require(script.Parent:WaitForChild("DirtRules"))

local FriendWashRules = {}

FriendWashRules.FLAG = "friendWash"
FriendWashRules.REMOTE = "RequestFriendWash"
FriendWashRules.DAY_CAP = 20 -- friend washes a helper may finish a day
FriendWashRules.BELL_SOURCE = "friendWash" -- the ChristmasRules.EARN key (2 bells)
-- Player attribute on the tub's owner: the friend wash's progress, 0 to 1; nil while nobody is helping there.
FriendWashRules.PROGRESS_ATTRIBUTE = "FriendWash"
-- Player attributes on the tub's owner, set with the progress and cleared with it (issue 2172): which cat is in the
-- tub (its kind) and the dirt level it came in at, so every device can show the same cat. Display only.
FriendWashRules.CAT_ATTRIBUTE = "FriendWashCat"
FriendWashRules.DIRT_ATTRIBUTE = "FriendWashDirt"
-- Player attribute on the helper: friend washes left today; nil while the switch is off or before the save loads.
FriendWashRules.LEFT_ATTRIBUTE = "FriendWashesLeft"
FriendWashRules.PROMPT_REACH = 8 -- studs from the tub at which the client shows the prompt
FriendWashRules.REACH = 12 -- studs from the tub the server allows, a little more for lag
FriendWashRules.BASE_SECONDS = 20 -- a dirt level 1 cat
FriendWashRules.SECONDS_PER_DIRT = 5 -- each dirt level above 1 adds this

export type Day = { day: number, count: number }

-- How long a friend wash of a cat at dirt level `dirt` takes.
function FriendWashRules.seconds(dirt: number): number
	local level = DirtRules.clean(dirt) or 1
	return FriendWashRules.BASE_SECONDS + (level - 1) * FriendWashRules.SECONDS_PER_DIRT
end

-- The coins one friend wash pays, to the owner and to the helper each: the customer's coins for that dirt level, as a
-- hand wash's base, at least 1.
function FriendWashRules.coins(kind: string, dirt: number): number
	local base = CatRules.pay(kind).coins * DirtRules.PAY[DirtRules.clean(dirt) or 1]
	return math.max(1, math.floor(base + 0.5))
end

-- The saved day counter made safe for `today`: a fresh one on a new day or for anything malformed.
function FriendWashRules.clean(raw: unknown, today: number): Day
	if type(raw) == "table" then
		local day, count = (raw :: any).day, (raw :: any).count
		if
			day == today
			and type(count) == "number"
			and count == count
			and count >= 0
			and count <= FriendWashRules.DAY_CAP
		then
			return { day = today, count = math.floor(count) }
		end
	end
	return { day = today, count = 0 }
end

-- Friend washes left today on that counter.
function FriendWashRules.left(day: Day): number
	return math.max(0, FriendWashRules.DAY_CAP - day.count)
end

-- Whether `helper` may start helping at `owner`'s tub, and if not the reason: "self", "stranger", "closed", "busy",
-- "cap" or "far". `friends` is Roblox's answer, `open` whether the owner lets visitors in, `busy` whether someone is
-- helping at that tub already or the helper is helping elsewhere, `distance` from the helper to the tub.
function FriendWashRules.check(
	isSelf: boolean,
	friends: boolean,
	open: boolean,
	busy: boolean,
	left: number,
	distance: number
): (boolean, string?)
	if isSelf then
		return false, "self"
	elseif not friends then
		return false, "stranger"
	elseif not open then
		return false, "closed"
	elseif busy then
		return false, "busy"
	elseif left <= 0 then
		return false, "cap"
	elseif distance ~= distance or distance > FriendWashRules.REACH then
		return false, "far"
	end
	return true, nil
end

-- The first place in a helper line (SpaService.lineForWorkers) a friend may take: not reserved for the owner.
function FriendWashRules.pick(line: { any }): number?
	for place, entry in line do
		if type(entry) == "table" and entry.reserved == false then
			return place
		end
	end
	return nil
end

-- The asset name of the dirty sitting cat of `kind` (as WorkerService.seatCat), or nil for anything but a plain name.
function FriendWashRules.catAsset(kind: unknown): string?
	if type(kind) ~= "string" or kind == "" or #kind > 40 or string.find(kind, "[^%w_]") then
		return nil
	end
	return `CleanACat_Cat_{kind}_Dirty_Sit`
end

-- The progress shown over the tub: 0 to 1 in steps of 1/50, so the attribute changes a few times a second at most.
function FriendWashRules.progress(started: number, seconds: number, now: number): number
	if seconds <= 0 then
		return 1
	end
	return math.floor(math.clamp((now - started) / seconds, 0, 1) * 50) / 50
end

return table.freeze(FriendWashRules)
