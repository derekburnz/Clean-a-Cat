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

local QuestTabsViewRules = {}

QuestTabsViewRules.FLAG = "questPassAwards"
QuestTabsViewRules.AWARDS = "Awards"
QuestTabsViewRules.PASS = "Pass"
QuestTabsViewRules.TITLES = "Titles"
QuestTabsViewRules.OPEN_PASS = "Open"
QuestTabsViewRules.WEAR = "Wear"
QuestTabsViewRules.WORN = "On"
QuestTabsViewRules.CLAIM = "Claim"
QuestTabsViewRules.AWARDS_NOTE = "Every star gives a reward"
QuestTabsViewRules.MAX_STARS = 10 -- a track never draws more stars than this

export type Tab = "today" | "week" | "awards" | "pass"

export type Track = {
	id: string,
	name: string, -- "Cat Washer"
	icon: string, -- a UI Icons key
	count: number, -- how far the player is
	target: number, -- the next star's target (the last one once all are won)
	stars: number, -- stars won
	tiers: number, -- stars in the track
	reward: string?, -- what the next star gives, in a few words ("200 coins")
	title: string?, -- the title the next star gives, if any
	ready: boolean, -- a star is won and waits for its Claim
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

-- The tabs in order: Today, This week (when there are weekly quests), then with the switch Awards (when the server
-- sent any track) and Pass (while a season runs).
function QuestTabsViewRules.tabs(
	on: boolean,
	weekly: boolean,
	awards: boolean,
	pass: boolean
): { Tab }
	local out: { Tab } = { "today" }
	if weekly then
		out[#out + 1] = "week" :: Tab
	end
	if on and awards then
		out[#out + 1] = "awards" :: Tab
	end
	if on and pass then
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

-- The awards as the controller hands them, read with care: anything that is not a track or a title is left out.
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
						stars = math.min(count(item.stars), tiers),
						tiers = tiers,
						reward = text(item.reward),
						title = text(item.title),
						ready = item.ready == true,
					})
				end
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
	return track.stars >= track.tiers and not track.ready
end

-- The bar's fill, 0 to 1 (full once every star is won).
function QuestTabsViewRules.fill(track: Track): number
	if QuestTabsViewRules.full(track) or track.ready then
		return 1
	end
	return math.clamp(track.count / track.target, 0, 1)
end

-- The bar's words: "12 / 50", the target once the track is full.
function QuestTabsViewRules.countText(track: Track): string
	local shown = if QuestTabsViewRules.full(track) or track.ready
		then track.target
		else math.min(track.count, track.target)
	return `{shown} / {track.target}`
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
