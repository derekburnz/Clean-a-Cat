--!strict
-- QuestTabsViewRules: the Quests window's two extra tabs (issue 2215, switch questPassAwards, off by default), styled
-- after the reference quest window (style only): Awards and Pass beside Today and This week.
--   Awards: one card per achievement track (issue 2184): its picture, name, a bar to the next star, the stars won so
--   far and what the next star gives. The titles the tracks give sit inside Awards, under the tracks: owned ones can
--   be worn with one tap, the rest show a lock and which track gives them.
--   Pass: a short CatPass card (level, the bar to the next level, days left, the rewards waiting, the next level's
--   two rewards) with one big button that opens the CatPass window, so the pass is found from Quests too. Claims stay
--   in the CatPass window.
-- The UI only reads and reports taps; the server decides every claim and wear. Pure, so
-- tests/specs/QuestTabsViewRules.spec.luau covers it.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local CatPassViewRules = require(script.Parent:WaitForChild("CatPassViewRules"))
local PerkRules = require(script.Parent:WaitForChild("PerkRules"))
local QuestCardViewRules = require(script.Parent:WaitForChild("QuestCardViewRules"))
local TitleRules = require(script.Parent:WaitForChild("TitleRules"))

local QuestTabsViewRules = {}

QuestTabsViewRules.FLAG = "questPassAwards"
QuestTabsViewRules.AWARDS = "Awards"
-- (switch achieveLook, issue 5174) the tab's new name, and its cards coloured like the quest cards
QuestTabsViewRules.LOOK_FLAG = "achieveLook"
QuestTabsViewRules.ACHIEVEMENTS = "Achievements"
QuestTabsViewRules.PASS = "Pass"
QuestTabsViewRules.TITLES = "Titles"
QuestTabsViewRules.OPEN_PASS = "Open"
QuestTabsViewRules.WEAR = "Wear"
QuestTabsViewRules.WORN = "On"
QuestTabsViewRules.CLAIM = "Claim"
QuestTabsViewRules.AWARDS_NOTE = "Every star gives a reward"
QuestTabsViewRules.MAX_STARS = 10 -- a track never draws more stars than this
-- (issue 2184's rows) an achievement track has no last tier, so its stars come in rounds of five: the fifth star of a
-- round is the one that also gives a crate
QuestTabsViewRules.ROUND = 5

-- (switch titlesTab, issue 5220) the titles leave the foot of the Achievements tab for a tab of their own
QuestTabsViewRules.TITLES_FLAG = "titlesTab"
QuestTabsViewRules.TAKE_OFF = "Take off"

export type Tab = "today" | "week" | "awards" | "titles" | "pass"

-- (achieveLook) A card's colour: each track keeps its own, one its picture stands out on; "done" and "locked" are states.
export type Face = "blue" | "red" | "pink" | "gold" | "teal" | "done" | "locked"
local FACES: { [string]: Face } = {
	wash = "blue",
	stars = "red",
	coins = "pink",
	crates = "gold",
	dirty = "teal",
	bows = "gold",
}

function QuestTabsViewRules.face(id: string): Face
	return FACES[id] or "blue"
end

export type Track = {
	id: string,
	name: string, -- "Cat Washer"
	icon: string, -- a UI Icons key
	count: number, -- how far the player is
	target: number, -- the next star's target (the last one once all are won)
	start: number, -- where the bar starts: the last star's target (0 for the first)
	stars: number, -- stars won
	won: number, -- every star claimed, over all rounds of five (a title asks for the third, fifth or seventh)
	tiers: number, -- stars in the track
	reward: string?, -- what the next star gives, in a few words ("200 coins")
	coins: number, -- the coins in it, 0 for none
	crate: string?, -- the kind of crate in it (AchievementRules.Row.crateKind)
	title: string?, -- the title the next star gives, if any
	ready: boolean, -- a star is won and waits for its Claim
	done: boolean, -- every star is won and claimed
}

export type Title = {
	id: string,
	name: string, -- "Rookie Washer"
	icon: string, -- a UI Icons key: its track's picture
	owned: boolean,
	worn: boolean,
	from: string?, -- the track that gives it, for a locked title
	bonus: string?, -- what wearing it gives, in a few words
}

export type Awards = {
	tracks: { Track },
	titles: { Title },
}

-- (passButton, issue 2565) the switch that gives the CatPass its own top bar button: with it on, no Pass tab here
QuestTabsViewRules.PASS_BUTTON = "passButton"

-- The tabs in order: Today, This week (when there are weekly quests), then with the switch Awards (when the server
-- sent any track) and Pass (while a season runs, and not while the pass has its own button: `ownButton`).
function QuestTabsViewRules.tabs(
	on: boolean,
	weekly: boolean,
	awards: boolean,
	pass: boolean,
	ownButton: boolean?,
	titles: boolean? -- (titlesTab) the server sent titles and they have their own tab
): { Tab }
	local out: { Tab } = { "today" }
	if weekly then
		out[#out + 1] = "week" :: Tab
	end
	if on and awards then
		out[#out + 1] = "awards" :: Tab
	end
	if on and titles then
		out[#out + 1] = "titles" :: Tab
	end
	if on and pass and not ownButton then
		out[#out + 1] = "pass" :: Tab
	end
	return out
end

-- The tab to show: `want` when it is in `tabs`, else the first.
function QuestTabsViewRules.pick(tabs: { Tab }, want: Tab): Tab
	return if table.find(tabs, want) then want else tabs[1]
end

local function text(value: unknown, fallback: string?): string?
	if type(value) == "string" and #value > 0 and #value <= 60 then
		return value
	end
	return fallback
end

local function count(value: unknown): number
	if type(value) == "number" and value == value and value >= 0 and value < 1e12 then
		return math.floor(value)
	end
	return 0
end

-- One achievement row as issue 2184's Achievements remote sends it (AchievementRules.cleanRows): key, icon, text,
-- tier (stars claimed), count, target (next), from (the bar's start), ready, done, coins (next reward), crate.
local function fromRow(item: { [any]: any }): Track?
	local id, name = text(item.key), text(item.text)
	if id == nil or name == nil then
		return nil
	end
	local claimed = count(item.tier)
	local done = item.done == true
	local target = math.max(1, count(item.target))
	local reward: string? = nil
	local coins = count(item.coins)
	if coins > 0 then
		reward = `{coins} coins`
	end
	if item.crate == true then
		reward = if reward then `{reward} + crate` else "Crate"
	end
	return {
		id = id,
		name = name,
		icon = text(item.icon, "Star") :: string,
		count = count(item.count),
		target = target,
		start = math.min(count(item.from), target - 1),
		stars = if done then QuestTabsViewRules.ROUND else claimed % QuestTabsViewRules.ROUND,
		won = claimed,
		tiers = QuestTabsViewRules.ROUND,
		reward = reward,
		coins = coins,
		crate = if item.crate == true then text(item.crateKind, "normal") else nil,
		title = nil,
		ready = not done and item.ready == true,
		done = done,
	}
end

-- One title as issue 2184's TitleRules.cleanEntries gives it: key, name, icon (its bonus picture), trackIcon, tier,
-- owned, worn, owns and wears (the bonus percent owned and worn).
local function fromTitle(item: { [any]: any }): Title?
	local id, name = text(item.key), text(item.name)
	if id == nil or name == nil then
		return nil
	end
	local owned = item.owned == true
	local owns, wears = count(item.owns), count(item.wears)
	return {
		id = id,
		name = name,
		icon = text(item.icon, text(item.trackIcon, "Crown")) :: string,
		owned = owned,
		worn = owned and item.worn == true,
		from = nil, -- a locked title says "Win more stars"; its picture shows the bonus
		bonus = if owns > 0 or wears > 0 then `+{owns}% owned, +{wears}% worn` else nil,
	}
end

-- The awards as the controller hands them, read with care: anything that is not a track or a title is left out.
-- `tracks` and `titles` are this module's own shapes; `rows` and `titleEntries` are issue 2184's, as its
-- Achievements remote sends them.
function QuestTabsViewRules.clean(raw: unknown): Awards
	local out: Awards = { tracks = {}, titles = {} }
	if type(raw) ~= "table" then
		return out
	end
	local box = raw :: { [any]: any }
	if type(box.tracks) == "table" then
		for _, item in box.tracks do
			if type(item) == "table" then
				local id, name = text(item.id), text(item.name)
				local tiers = math.min(count(item.tiers), QuestTabsViewRules.MAX_STARS)
				if id and name and tiers > 0 then
					table.insert(out.tracks, {
						id = id,
						name = name,
						icon = text(item.icon, "Star") :: string,
						count = count(item.count),
						target = math.max(1, count(item.target)),
						start = 0,
						stars = math.min(count(item.stars), tiers),
						won = math.min(count(item.stars), tiers),
						tiers = tiers,
						reward = text(item.reward),
						coins = count(item.coins),
						crate = nil,
						title = text(item.title),
						ready = item.ready == true,
						done = false,
					})
				end
			end
		end
	end
	if type(box.rows) == "table" then
		for _, item in box.rows do
			local track = if type(item) == "table" then fromRow(item) else nil
			if track then
				table.insert(out.tracks, track)
			end
		end
	end
	if type(box.titleEntries) == "table" then
		for _, item in box.titleEntries do
			local title = if type(item) == "table" then fromTitle(item) else nil
			if title then
				table.insert(out.titles, title)
			end
		end
	end
	if type(box.titles) == "table" then
		for _, item in box.titles do
			if type(item) == "table" then
				local id, name = text(item.id), text(item.name)
				if id and name then
					local owned = item.owned == true
					table.insert(out.titles, {
						id = id,
						name = name,
						icon = text(item.icon, "Crown") :: string,
						owned = owned,
						worn = owned and item.worn == true,
						from = text(item.from),
						bonus = text(item.bonus),
					})
				end
			end
		end
	end
	return out
end

-- Whether a track has won every star.
function QuestTabsViewRules.full(track: Track): boolean
	return track.done or (track.stars >= track.tiers and not track.ready)
end

-- The bar's fill, 0 to 1 (full once every star is won).
function QuestTabsViewRules.fill(track: Track): number
	if QuestTabsViewRules.full(track) or track.ready then
		return 1
	end
	local span = track.target - track.start
	return if span > 0 then math.clamp((track.count - track.start) / span, 0, 1) else 0
end

-- The bar's words: "12 / 50", the target once the track is full.
function QuestTabsViewRules.countText(track: Track): string
	local shown = if QuestTabsViewRules.full(track) or track.ready
		then track.target
		else math.min(track.count, track.target)
	return `{shown} / {track.target}`
end

-- (achieveLook) The same with commas, for the big numbers: "29,197 / 75,000".
function QuestTabsViewRules.countShort(track: Track): string
	return (
		string.gsub(QuestTabsViewRules.countText(track), "%d+", function(digits)
			return QuestCardViewRules.amount(tonumber(digits) or 0)
		end)
	)
end

-- The line under the bar: what the next star gives ("Next star: 200 coins + title Rookie Washer"), or "Every star
-- won!" once full.
function QuestTabsViewRules.nextLine(track: Track): string
	if QuestTabsViewRules.full(track) then
		return "Every star won!"
	end
	local parts = {}
	if track.reward then
		table.insert(parts, track.reward)
	end
	if track.title then
		table.insert(parts, `title "{track.title}"`)
	end
	if #parts == 0 then
		return "Next star"
	end
	return "Next star: " .. table.concat(parts, " + ")
end

-- A title's line: its bonus when owned, else which track gives it.
function QuestTabsViewRules.titleLine(title: Title): string
	if title.owned then
		return title.bonus or ""
	end
	return if title.from then `From {title.from}` else "Win more stars"
end

-- (titlesTab) One title as its tab draws it, and the achievement that gives it with its three titles.
export type TitleTile = {
	id: string,
	name: string,
	owned: boolean,
	worn: boolean,
	bonus: string, -- what it gives while worn: "+3%"
	stars: string, -- the stars won of those it asks for: "1/3"
	rank: number, -- 1 bronze, 2 silver, 3 gold
}
export type TitleGroup = {
	id: string, -- the track's
	name: string, -- "Wash cats"
	icon: string,
	perk: string, -- what its titles add to: "Faster wash"
	perkIcon: string,
	tiles: { TitleTile },
}

local function percent(share: number): string
	return `+{math.floor(share * 100 + 0.5)}%`
end

-- The titles by achievement, in the order the server sends the tracks. A title this build does not know is left out.
function QuestTabsViewRules.titleGroups(awards: Awards): { TitleGroup }
	local out: { TitleGroup } = {}
	for _, track in awards.tracks do
		local group: TitleGroup? = nil
		for _, title in awards.titles do
			local rule = TitleRules.get(title.id)
			if rule and rule.track == track.id then
				local words = PerkRules.SAY[rule.perk] or ""
				local into: TitleGroup = group
					or {
						id = track.id,
						name = track.name,
						icon = track.icon,
						perk = string.upper(string.sub(words, 1, 1)) .. string.sub(words, 2),
						perkIcon = TitleRules.PERK_ICON[rule.perk] or "Star",
						tiles = {},
					}
				group = into
				table.insert(into.tiles, {
					id = title.id,
					name = title.name,
					owned = title.owned,
					worn = title.worn,
					bonus = percent(TitleRules.wornShare(rule)),
					stars = `{math.min(track.won, rule.tier)}/{rule.tier}`,
					rank = #into.tiles + 1,
				})
			end
		end
		if group then
			table.insert(out, group)
		end
	end
	return out
end

export type Wearing = {
	name: string?, -- the worn title, nil for none
	line: string, -- what it gives, or how to get or wear one
	owned: number,
	total: number,
}

-- The card at the top of the Titles tab.
function QuestTabsViewRules.wearing(groups: { TitleGroup }): Wearing
	local out: Wearing = { name = nil, line = "", owned = 0, total = 0 }
	for _, group in groups do
		for _, tile in group.tiles do
			out.total += 1
			if tile.owned then
				out.owned += 1
			end
			if tile.worn then
				out.name = tile.name
				out.line = `{tile.bonus} {string.lower(group.perk)}, on your spa sign`
			end
		end
	end
	if out.name == nil then
		out.line = if out.owned > 0
			then "Tap a title to wear it"
			else "Win 3 stars in an achievement to get one"
	end
	return out
end

-- How many stars wait for a Claim (the Awards tab's red dot).
function QuestTabsViewRules.waiting(awards: Awards): number
	local n = 0
	for _, track in awards.tracks do
		if track.ready then
			n += 1
		end
	end
	return n
end

-- The tracks in the order the Awards tab draws them (issue 2735): those with a star waiting for its Claim first, so
-- the red count leads straight to a row on screen on a small phone, then the rest; each group keeps the server's order.
function QuestTabsViewRules.readyFirst(tracks: { Track }): { Track }
	local out: { Track } = {}
	for _, track in tracks do
		if track.ready then
			table.insert(out, track)
		end
	end
	for _, track in tracks do
		if not track.ready then
			table.insert(out, track)
		end
	end
	return out
end

export type PassCard = {
	level: string, -- "Level 3"
	points: string, -- "40 / 100"
	fill: number,
	days: string, -- "23 days"
	waiting: number, -- rewards waiting for a Claim in the CatPass window
	next: number?, -- the level the card previews (nil past the last)
	free: CatPassViewRules.Cell?,
	paid: CatPassViewRules.Cell?,
}

-- The Pass tab's card from the CatPass state.
function QuestTabsViewRules.passCard(
	state: CatPassRules.State,
	isOn: ((string) -> boolean)?
): PassCard
	local columns = CatPassViewRules.columns(state, isOn)
	local nextLevel = if state.level < CatPassRules.LEVELS then state.level + 1 else nil
	local column = if nextLevel then columns[nextLevel] else nil
	return {
		level = CatPassViewRules.levelText(state),
		points = CatPassViewRules.pointsText(state),
		fill = CatPassViewRules.fill(state),
		days = CatPassViewRules.daysText(state),
		waiting = CatPassViewRules.waiting(columns),
		next = nextLevel,
		free = if column then column.free else nil,
		paid = if column then column.paid else nil,
	}
end

-- The red dot's words: the count, "9+" past nine.
function QuestTabsViewRules.dotText(n: number): string
	return if n > 9 then "9+" else tostring(n)
end

return QuestTabsViewRules
