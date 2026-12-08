--!strict
-- RareShoutRules: rare moments shared (issue 2057, switch rareShout). When a player gets a Legendary pet from a crate
-- or washes a Legendary customer by hand, every server of the game shows its players a short banner with the pet's or
-- cat's picture and the player's display name, so everyone sees that rare things really happen.
-- Pure, so tests/specs/RareShoutRules.spec.luau covers it. RareShoutService sends and hears the shouts over
-- MessagingService (Roblox's web of messages between the servers of one game); the banner is a notice card
-- (UI/ToastCard) in gold that shows SHOW_SECONDS, and the Settings card's "Rare finds" switch hides it.
-- A shout carries the display name, the pet or cat and a random tag of the server's own send, never a user id.

local RareShoutRules = {}

RareShoutRules.FLAG = "rareShout"
RareShoutRules.TOPIC = "CleanACat_RareShout"
RareShoutRules.SHOW_EVERY = 30 -- seconds: at most one banner each this long on one server; the rest wait in line
RareShoutRules.SHOW_SECONDS = 4 -- seconds a banner shows
RareShoutRules.QUEUE_MAX = 5 -- shouts waiting on one server; past it the oldest is dropped
RareShoutRules.MAX_WAIT = 150 -- seconds: a shout still waiting this long is old news and dropped
RareShoutRules.SEND_EVERY = 60 -- seconds: one player sends at most one shout each this long
RareShoutRules.NAME_MAX = 20 -- Roblox display names are 3 to 20 characters
RareShoutRules.TAG_MAX = 40
RareShoutRules.SOMEONE = "Someone" -- the name sent when a display name has letters the banner cannot show

export type Sort = "pet" | "cat"
export type Shout = { who: string, what: string, sort: Sort, tag: string }

-- A display name as a banner may show it: letters, digits, underscores and spaces, else nil (RareShoutService then
-- sends SOMEONE). Anything else could break the banner's words.
function RareShoutRules.cleanName(raw: unknown): string?
	if type(raw) ~= "string" or #raw < 1 or #raw > RareShoutRules.NAME_MAX then
		return nil
	end
	if string.match(raw, "^[%w_ ]+$") == nil then
		return nil
	end
	return raw
end

-- True when a shout should go out for `sort` `what`: a Legendary pet (rarity from CrateRules.rarityOf) or a
-- Legendary customer (CatRules.rarityOf). `rarityOf` is the one for that sort.
function RareShoutRules.worthy(what: string, rarityOf: (string) -> string?): boolean
	return rarityOf(what) == "Legendary"
end

-- The message a server publishes: a small table MessagingService sends as JSON.
function RareShoutRules.message(
	who: string,
	what: string,
	sort: Sort,
	tag: string
): { [string]: string }
	return { kind = "rare", who = who, what = what, sort = sort, tag = tag }
end

-- The shout in a message's Data (the JSON text, or a table already decoded), or nil for anything else.
-- `decode` turns JSON text into a value and may error (the server passes HttpService:JSONDecode); `petRarity` and
-- `catRarity` check the pet or cat is a real Legendary, so a stray or forged message shows nothing.
function RareShoutRules.parse(
	data: unknown,
	decode: (string) -> unknown,
	petRarity: (string) -> string?,
	catRarity: (string) -> string?
): Shout?
	local value: unknown = data
	if type(data) == "string" then
		if #data > 300 then
			return nil
		end
		local ok, decoded = pcall(decode, data)
		if not ok then
			return nil
		end
		value = decoded
	end
	if type(value) ~= "table" then
		return nil
	end
	local message = value :: { [any]: any }
	if message.kind ~= "rare" then
		return nil
	end
	local who = RareShoutRules.cleanName(message.who)
	local what: unknown = message.what
	local sort: unknown = message.sort
	local tag: unknown = message.tag
	if who == nil or type(what) ~= "string" or #what > 40 then
		return nil
	end
	if type(tag) ~= "string" or #tag > RareShoutRules.TAG_MAX then
		return nil
	end
	local rarityOf = if sort == "pet" then petRarity elseif sort == "cat" then catRarity else nil
	if rarityOf == nil or not RareShoutRules.worthy(what, rarityOf) then
		return nil
	end
	return { who = who, what = what, sort = sort :: Sort, tag = tag }
end

-- What the banner says.
function RareShoutRules.text(who: string, what: string, sort: Sort): string
	if sort == "pet" then
		return `{who} found {what}, a Legendary pet!`
	end
	return `{who} washed {what}, a Legendary cat!`
end

-- True when a notice's words are a banner's (the gold card, shown SHOW_SECONDS).
function RareShoutRules.isShout(text: string): boolean
	return string.match(text, "^[%w_ ]+ found %w+, a Legendary pet!$") ~= nil
		or string.match(text, "^[%w_ ]+ washed %w+, a Legendary cat!$") ~= nil
end

export type Line = { shouts: { { shout: Shout, at: number } }, lastShown: number }

function RareShoutRules.newLine(): Line
	return { shouts = {}, lastShown = -math.huge }
end

-- Puts `shout`, heard at `now`, at the back of the line; past QUEUE_MAX the oldest waiting goes.
function RareShoutRules.push(line: Line, shout: Shout, now: number)
	table.insert(line.shouts, { shout = shout, at = now })
	while #line.shouts > RareShoutRules.QUEUE_MAX do
		table.remove(line.shouts, 1)
	end
end

-- The shout to show at `now`, taken off the line, or nil: none waiting, or the last was under SHOW_EVERY ago.
-- Shouts that waited past MAX_WAIT are dropped.
function RareShoutRules.take(line: Line, now: number): Shout?
	while #line.shouts > 0 and now - line.shouts[1].at > RareShoutRules.MAX_WAIT do
		table.remove(line.shouts, 1)
	end
	if #line.shouts == 0 or now - line.lastShown < RareShoutRules.SHOW_EVERY then
		return nil
	end
	local first = table.remove(line.shouts, 1)
	line.lastShown = now
	return if first then first.shout else nil
end

return table.freeze(RareShoutRules)
