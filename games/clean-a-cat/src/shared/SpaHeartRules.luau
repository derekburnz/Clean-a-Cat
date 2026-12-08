--!strict
-- SpaHeartRules: spa hearts (issue 2187, Derek 2026-12-08: "you could do the heart thing too, where people can like
-- each other's shops"), behind the switch spaHearts. Not the Roblox like ask (LikeAskService) and not the wash's heart
-- bar (HeartRules): everything here is named SpaHeart.
--
-- A small wooden heart sign stands at each spa's gate, beside the name sign (issue 2186 builds that one; this is a
-- separate model so the two never share a file). Another player taps it once to like that spa: one like per player per
-- spa, never their own, checked on the server (SpaHeartService). The sign shows a heart picture and the count; a
-- player who already liked that spa sees the heart filled. No reward for liking, never sold.
--
-- The count and the liker keys live in the spa owner's save (save.spaHearts). A liker key is the liker's user id as a
-- string and stays on the server: clients get only each sign's count (an attribute) and, for themselves alone, which
-- signs they already liked (SpaHeartLiked). No names or ids go to any client. Pure, so
-- tests/specs/SpaHeartRules.spec.luau covers it.
local SpaHeartRules = {}

SpaHeartRules.FLAG = "spaHearts"
SpaHeartRules.REMOTE = "LikeSpa" -- client -> server (slot)
SpaHeartRules.STATE_REMOTE = "SpaHeartLiked" -- server -> one client ({ number }: the slots they liked)

-- The sign: Model-Agent's model when it is in ReplicatedStorage.Assets, else a placeholder built in code (PH_).
SpaHeartRules.ASSET = "CleanACat_Prop_HeartSign"
SpaHeartRules.NAME = "SpaHeartSign" -- in the plot's Props folder
SpaHeartRules.FACE = "HeartFace" -- the board part the client draws on (its Front face)
SpaHeartRules.PAD = "HeartPad" -- the Attachment that holds the tap prompt
-- Where it stands: the plot's Attachment SPOT when the model has one (the model area may add it beside its name sign),
-- else OFFSET studs in the frame of the plot's FALLBACK_SPOT, the opening spot out front where the gate is.
SpaHeartRules.SPOT = "SpotHeartSign"
SpaHeartRules.FALLBACK_SPOT = "SpotOpening"
SpaHeartRules.OFFSET = Vector3.new(7, 0, 0)

-- Sign attributes the server sets and every client reads.
SpaHeartRules.SLOT_ATTRIBUTE = "SpaHeartSlot" -- the plot slot the sign stands in
SpaHeartRules.COUNT_ATTRIBUTE = "SpaHearts" -- the owner's heart count; 0 while nobody has the plot

SpaHeartRules.REACH = 16 -- studs from the sign a like is taken at on the server (the prompt's is PROMPT_REACH)
SpaHeartRules.PROMPT_REACH = 10
SpaHeartRules.MAX_KEPT = 2000 -- liker keys kept a spa, newest last; past it the oldest goes (and could like again)
SpaHeartRules.MAX_COUNT = 999999999

export type State = { count: number, likers: { string } }

-- A fresh state.
function SpaHeartRules.empty(): State
	return { count = 0, likers = {} }
end

-- A save's spaHearts made safe: a whole count from 0 to MAX_COUNT, at least the number of kept keys, and the keys as
-- unique strings, the newest MAX_KEPT. Anything broken reads as a fresh state.
function SpaHeartRules.clean(raw: unknown): State
	if type(raw) ~= "table" then
		return SpaHeartRules.empty()
	end
	local t = raw :: { [any]: any }
	local likers: { string } = {}
	local seen: { [string]: boolean } = {}
	local list = t.likers
	if type(list) == "table" then
		for _, key in ipairs(list :: { any }) do
			if type(key) == "string" and key ~= "" and #key <= 24 and not seen[key] then
				seen[key] = true
				table.insert(likers, key)
			end
		end
	end
	while #likers > SpaHeartRules.MAX_KEPT do
		table.remove(likers, 1)
	end
	local count = t.count
	local n = if type(count) == "number" and count == count then math.floor(count) else 0
	n = math.clamp(math.max(n, #likers), 0, SpaHeartRules.MAX_COUNT)
	return { count = n, likers = likers }
end

-- A player's liker key: their user id as a string; nil for a guest or a test player without a real id.
function SpaHeartRules.keyOf(userId: number): string?
	if type(userId) ~= "number" or userId ~= userId or userId < 1 or userId % 1 ~= 0 then
		return nil
	end
	return string.format("%d", userId)
end

function SpaHeartRules.has(state: State, key: string): boolean
	return table.find(state.likers, key) ~= nil
end

-- May `liker` like the spa of `owner` with this state? Nil keys are guests. Returns the reason when not.
function SpaHeartRules.canLike(state: State, liker: string?, owner: string?): (boolean, string?)
	if liker == nil or owner == nil then
		return false, "guest"
	end
	if liker == owner then
		return false, "own"
	end
	if SpaHeartRules.has(state, liker) then
		return false, "already"
	end
	return true, nil
end

-- The state after `key` likes it (check canLike first): one more heart, the key kept, the oldest past MAX_KEPT gone.
function SpaHeartRules.like(state: State, key: string): State
	local likers = table.clone(state.likers)
	table.insert(likers, key)
	while #likers > SpaHeartRules.MAX_KEPT do
		table.remove(likers, 1)
	end
	return { count = math.min(state.count + 1, SpaHeartRules.MAX_COUNT), likers = likers }
end

-- The count as the sign shows it: 0 to 999 as is, then 1.2K, 12K, 120K, 1.2M (one decimal under 10, rounded down).
function SpaHeartRules.shown(count: number): string
	local n = math.max(0, math.floor(count))
	local function short(value: number, unit: string): string
		if value < 10 then
			local tenths = math.floor(value * 10)
			if tenths % 10 == 0 then
				return `{tenths // 10}{unit}`
			end
			return string.format("%d.%d%s", tenths // 10, tenths % 10, unit)
		end
		return `{math.floor(value)}{unit}`
	end
	if n < 1000 then
		return tostring(n)
	elseif n < 1000000 then
		return short(n / 1000, "K")
	end
	return short(n / 1000000, "M")
end

-- The liked slots as a sorted list, from a set; what SpaHeartLiked sends.
function SpaHeartRules.slotList(set: { [number]: boolean }): { number }
	local out: { number } = {}
	for slot, on in set do
		if on then
			table.insert(out, slot)
		end
	end
	table.sort(out)
	return out
end

return SpaHeartRules
