--!strict
-- PassPitchRules (switch passPitch, issue 4616): what the Shop's CatPass tab sells, from the CatPass's own paid track
-- (CatPassRules.rewards), so the page never promises a thing the pass does not give.
--   cards(rewards)          the paid rewards a player can see on a cat or in the spa, by level, each with its picture
--   eventNote(cards)        by when the Winter Bells prizes must be claimed, nil with none shown
--   extras(rewards)         the rest added up: coins, Finish nows and (noSkipRewards) the time at 2x coins
--   boostText(seconds)      that time in words: "2 h", "45 min"
--   ready(state)            how many paid rewards a buyer gets at once: every level already reached (CatPassRules.buy)
--   columns(width, least)   how many cards stand side by side
--   sale(...)               the true regular price to cross out and its tag, or nil: SaleRules decides, so a price is
--                           crossed out only while Roblox really sells the pass for less than its regular price
-- The pictures show the game's own models, drawn close up (issue 5177, assets/clean-a-cat/blender/pass_closeups.py; the
-- free track's are still pass_previews.py's renders). Their ids live here
-- and not in UI/HUD/Icons: every Icons picture is fetched as a player joins, and these are only for a player who looks
-- at the Shop. Pure, so tests/specs/PassPitchRules.spec.luau covers it.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local SaleRules = require(script.Parent:WaitForChild("SaleRules"))

local PassPitchRules = {}

PassPitchRules.FLAG = "passPitch"

-- The picture of each paid look and pet, by its reward's item. "" until it is uploaded: its card then shows the reward's
-- icon, as a new season's reward with no picture yet does.
-- Season 1 redrawn close up (issue 5177): group upload of 2026-12-29, run 52597591588; Review-QA's gate PR 5240.
PassPitchRules.PICS = table.freeze({
	ReindeerAntlers = "", -- stays empty: small, its two knobbed rods fail the image gate, so its icon shows
	SnowflakeCollar = "rbxassetid://104670555656474",
	StringLights = "rbxassetid://78174495188300",
	SnowyRoof = "rbxassetid://88665827321835",
	LitTree = "rbxassetid://129159776476018",
	FlowerCrown = "rbxassetid://123575557493481",
	Scarf = "rbxassetid://90448209583008",
	TopHat = "rbxassetid://136008766775635",
	Peach = "rbxassetid://98430913105402",
	Lilac = "rbxassetid://108265436892906",
	Pompom = "rbxassetid://123906571359036",
	-- season 2, Starry Nights (issue 4803): the paid ones redrawn close up (issue 5177, group
	-- upload of 2026-12-29, run 52606588767), the free ones of issue 4859
	RainbowCloud = "rbxassetid://117985795454287",
	Rainbow = "rbxassetid://74181715970007",
	StarShades = "rbxassetid://106705040524477",
	StarryNight = "rbxassetid://85023447722219",
	StargazerHat = "rbxassetid://98871064993347",
	MoonCollar = "rbxassetid://115387172303722",
	Moonbeam = "rbxassetid://92590869309084",
	NightCap = "rbxassetid://114349867866622",
	ShootingStar = "rbxassetid://130889420311964",
	Snooze = "rbxassetid://73810711116248",
}) :: { [string]: string }

-- The season's paid pet alone, large, for the CatPass menu's paid panel (UI/PassPanel). "" or none: the panel shows the
-- pet's portrait. Not PetWhole_, whose pictures are fitted to a circle.
PassPitchRules.PETS = table.freeze({
	Pompom = "rbxassetid://133062664909690",
	Snooze = "rbxassetid://71230950299685",
}) :: { [string]: string }

local SHOWN =
	table.freeze({ outfit = true, face = true, back = true, theme = true, pet = true }) :: {
		[string]: boolean,
	}

-- "Ends Jan 3" as "Jan 3": one date, the one the Winter Bells window says.
PassPitchRules.EVENT_BY = (string.gsub(ChristmasRules.FINISH_TEXT, "^Ends ", ""))

export type Card = {
	item: string,
	kind: string, -- "outfit", "face", "back", "theme" or "pet"
	words: string, -- "Reindeer antlers"
	level: number,
	icon: string, -- the UI Icons key under the picture while it loads
	picture: string, -- the picture's id, "" for none
	by: string?, -- an event prize: the last day it can be claimed, "Jan 3" (after it the level gives its season's prize)
}

function PassPitchRules.cards(rewards: { CatPassRules.Reward }): { Card }
	local out: { Card } = {}
	for level, first in rewards do
		local reward: CatPassRules.Reward? = first
		while reward do
			local item = reward.item
			if item and SHOWN[reward.kind] then
				table.insert(out, {
					item = item,
					kind = reward.kind,
					words = reward.text,
					level = level,
					icon = reward.icon,
					picture = PassPitchRules.PICS[item] or "",
					by = if reward.event and not reward.kept then PassPitchRules.EVENT_BY else nil,
				})
			end
			reward = reward.also
		end
	end
	return out
end

-- The card that stands beside the price: the highest level one of `kind` that is no event prize (those have a last
-- day, which only their own cards say), else the last of them all.
function PassPitchRules.star(cards: { Card }, kind: string): Card
	for index = #cards, 1, -1 do
		if cards[index].kind == kind and cards[index].by == nil then
			return cards[index]
		end
	end
	return cards[#cards]
end

-- The line under the cards while an event prize is among them, nil when none is.
function PassPitchRules.eventNote(cards: { Card }): string?
	for _, card in cards do
		if card.by then
			return `Winter Bells prizes: claim by {card.by}`
		end
	end
	return nil
end

export type Extras = { coins: number, finishes: number, boost: number } -- boost: seconds of 2x coins

function PassPitchRules.extras(rewards: { CatPassRules.Reward }): Extras
	local out = { coins = 0, finishes = 0, boost = 0 }
	for _, reward in rewards do
		if reward.kind == "coins" then
			out.coins += reward.coins or 0
		elseif reward.kind == "credit" then
			out.finishes += reward.count or 1
		elseif reward.kind == "boost" then
			out.boost += reward.seconds or 0
		end
	end
	return out
end

function PassPitchRules.boostText(seconds: number): string
	return if seconds >= 3600 and seconds % 3600 == 0
		then `{seconds // 3600} h`
		else `{seconds // 60} min`
end

-- 114000 as "114,000".
function PassPitchRules.grouped(n: number): string
	local text = tostring(math.floor(n))
	local changed = 1
	while changed > 0 do
		text, changed = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

function PassPitchRules.ready(state: CatPassRules.State): number
	if state.owned then
		return 0
	end
	return math.clamp(math.floor(state.level), 0, CatPassRules.LEVELS)
end

-- The line under the price: what a buyer gets at once, or that every level adds one.
function PassPitchRules.promise(state: CatPassRules.State): string
	local ready = PassPitchRules.ready(state)
	if ready == 1 then
		return "Get 1 reward right away"
	elseif ready > 1 then
		return `Get {ready} rewards right away`
	end
	return "A prize on every level"
end

PassPitchRules.GAP = 10 -- design px between two cards
PassPitchRules.MOST = 4 -- cards side by side

-- As many cards as fit side by side with each at least `least` design px wide: 1 to MOST.
function PassPitchRules.columns(width: number, least: number): number
	local gap = PassPitchRules.GAP
	return math.clamp(math.floor((width + gap) / (least + gap)), 1, PassPitchRules.MOST)
end

export type Sale = { was: number, off: string?, ends: string? }

function PassPitchRules.sale(
	product: string,
	price: number,
	isOn: (flag: string) -> boolean,
	now: number?,
	store: number? -- (ownPrice) the price the sale is about, where `price` is the player's own
): Sale?
	local full = store or price
	local was = SaleRules.was(SaleRules.REGULAR_PRODUCTS, product, full, isOn, now)
	if was == nil or price >= was then
		return nil
	end
	return { was = was, off = SaleRules.offWords(was, full), ends = SaleRules.endsWords(isOn, now) }
end

return table.freeze(PassPitchRules)
