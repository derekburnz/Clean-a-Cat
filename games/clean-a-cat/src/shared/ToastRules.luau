--!strict
-- ToastRules: the short notices as small cards (UI/ToastCard, switch toastCards, issue 877) and which kind of card a
-- notice gets. Pure, so tests/specs/ToastRules.spec.luau covers it.
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local RareShoutRules = require(script.Parent:WaitForChild("RareShoutRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))
local SupplyViewRules = require(script.Parent:WaitForChild("SupplyViewRules"))

local ToastRules = {}

ToastRules.FLAG = "toastCards"
-- (issue 1024) The big reward popup: a "You got it!" moment in the middle of the screen for a pet, a crate, a gift, a
-- check-in day or something bought, with its picture on a sunburst, as popular Roblox games show a reward.
ToastRules.POP_FLAG = "rewardPop"

-- (issue 3892) The crate popups put right: each crate's own picture, a picture the server named is shown, the first
-- crate's line never lands on an open crate window, and the pet card is solid (UI/RewardPop).
ToastRules.RIGHT_FLAG = "popRight"
-- The first crate's line (CrateController): it says where the crate is, so an open crate window makes it needless.
ToastRules.FIRST_CRATE = "You got a crate! Open it in Pets"

export type Look = "reward" | "warning" | "news" | "rare"

-- The card's type for a notice: mint for a reward, peach for a "not yet", lilac for news, gold for someone's Legendary
-- (switch rareShout, issue 2057).
function ToastRules.lookOf(text: string, kind: ("info" | "warning")?): Look
	if kind == "warning" then
		return "warning"
	end
	if RareShoutRules.isShout(text) then
		return "rare"
	end
	local lower = string.lower(text)
	if
		string.sub(text, 1, 1) == "+"
		or string.find(lower, "is yours", 1, true) ~= nil
		or string.find(lower, "is ready", 1, true) ~= nil
		or string.find(lower, "coins back", 1, true) ~= nil
	then
		return "reward"
	end
	if
		string.find(lower, "can't", 1, true) ~= nil
		or string.find(lower, "more coins to", 1, true) ~= nil
	then
		return "warning"
	end
	return "news"
end

export type Picture = { kind: "portrait" | "icon", name: string }

-- (popRight) The crate kind a notice's words name ("A free Bubble Crate is waiting", "Your gift crate is here!"), the
-- normal crate when they name none.
local CRATE_WORDS = {
	{ words = "royal", kind = "good" },
	{ words = "garden", kind = "garden" },
	{ words = "snow", kind = CrateRules.SNOW_KIND },
	{ words = "star crate", kind = "star" },
	{ words = "cosmetic", kind = CosmeticCrateRules.KIND },
	{ words = "gift", kind = CrateRules.GIFT_KIND },
}

function ToastRules.crateKind(text: string): string
	local lower = string.lower(text)
	for _, entry in CRATE_WORDS do
		if string.find(lower, entry.words, 1, true) ~= nil then
			return entry.kind
		end
	end
	return "normal"
end

-- (cosmeticCrates, issue 4743) `text` in small letters with no Cosmetic Crate in it: that is no pet crate, so words that
-- give only one say nothing about a crate in Pets.
local function petWords(text: string): string
	return (string.gsub(string.lower(text), "cosmetic crate", ""))
end

-- (switch cratePopOnce, issue 4137) Derek, 2026-12-23, on the daily gift's prize pop up: "after clicking claim it pops
-- up twice its repetitive only needs 1". A new player's first crate came from the Daily card: the claim's own pop up
-- showed the crate ("Royal Crate!", "Day 1"), then the first crate's line showed the same crate in a second one. With
-- the switch on, the first crate's line stays away when a claim's notice just named a crate; the Pets button's red
-- "!" still says where it is. CrateController waits ONCE_WAIT for the claim's notice, which may land a moment after
-- the crate itself.
ToastRules.ONCE_FLAG = "cratePopOnce"
ToastRules.ONCE_WAIT = 0.5 -- seconds the first crate's line waits for a claim's notice
ToastRules.ONCE_WINDOW = 3 -- a claim's notice this many seconds old or newer already showed the crate

-- (cratePopOnce) Whether notice `text` is a claim's reward that names a crate. `claim` is RewardBurstRules.isClaim
-- for it; a warning and the first crate's own line never are.
function ToastRules.crateClaim(text: string, kind: ("info" | "warning")?, claim: boolean): boolean
	if not claim or kind == "warning" or text == ToastRules.FIRST_CRATE then
		return false
	end
	return string.find(petWords(text), "crate", 1, true) ~= nil
end

-- (cratePopOnce) Whether the first crate's line still shows, `claimAgo` seconds after the last claim notice that
-- named a crate (math.huge for none).
function ToastRules.firstCrateDue(claimAgo: number, on: boolean): boolean
	return not (on and claimAgo >= 0 and claimAgo <= ToastRules.ONCE_WINDOW)
end

-- (switch visitorPopOnce, issue 4281) Derek, 2026-12-24, on a special visitor's crate: "no need to have 2 popups for
-- the special cat (catname left you a crate then right after you got a crate) just make it one". Whether notice `text`
-- is that visitor's line (SpaService: "Sherbet left you a crate!"): with the switch on it is the one pop up, and the
-- first crate's line stays away the same way it does after a claim (firstCrateDue).
ToastRules.VISITOR_FLAG = "visitorPopOnce"

function ToastRules.visitorCrate(text: string, kind: ("info" | "warning")?): boolean
	return kind ~= "warning" and string.find(text, " left you a crate!", 1, true) ~= nil
end

-- (switch crateOneLine, issue 4364) The third giver found this way: a bought crate, the group's gift crate, the 30
-- minute crate, a Snow Crate and a calendar door still showed two pop ups, since the two rules above each name one
-- giver. With the switch on any big pop up that names a pet crate is that crate's one pop up, whoever gave it, and
-- Suds's "You got a crate!" card stays away too (BubbleController): the Pets button's red "!" and the Main Quest say
-- where it is. The words follow the crate: with crateMenu on none stands in the spa, so they say Pets (popOf,
-- FreeRewardRules.playText).
ToastRules.LINE_FLAG = "crateOneLine"
local MENU_FLAG = "crateMenu" -- CrateViewRules.MENU_FLAG, which needs a longer chain of modules

-- (crateOneLine) Whether notice `text` gives this player a pet crate and shows it big. A Decor Crate is no pet crate,
-- and someone's Legendary in the town's news is not theirs.
function ToastRules.crateNotice(text: string, kind: ("info" | "warning")?): boolean
	local lower = string.lower(text)
	return text ~= ToastRules.FIRST_CRATE
		and string.find(petWords(text), "crate", 1, true) ~= nil
		and string.find(lower, "decor crate", 1, true) == nil
		and not RareShoutRules.isShout(text)
		and ToastRules.popOf(text, kind) ~= nil
end

-- (crateOneLine) Whether a held crate is in the Pets window, so words about it say Pets.
function ToastRules.crateInPets(isOn: ((flag: string) -> boolean)?): boolean
	return isOn ~= nil and isOn(ToastRules.LINE_FLAG) and isOn(MENU_FLAG)
end

-- (popRight) Whether the first crate's line stays away: a window that opens crates is already up.
function ToastRules.needless(text: string, crateOpen: boolean, on: boolean): boolean
	return on and crateOpen and text == ToastRules.FIRST_CRATE
end

-- The picture a notice shows (issue 1024: most notices came with none). `icon` is the cat or pet the server named;
-- `isPortrait(name)` says whether a cat or pet of that name has a portrait. A notice about a pet or cat shows its
-- face; anything else shows the HUD icon of what it gives. nil only when nothing fits. `isOn` reads the switches:
-- (popRight) a crate shows its own picture, the one the server named or the one its words name, and an icon the server
-- named shows when the words say nothing ("CatPass level 1! A reward waits." had an empty tab).
function ToastRules.pictureOf(
	text: string,
	icon: string?,
	isPortrait: (string) -> boolean,
	isOn: ((flag: string) -> boolean)?
): Picture?
	local right = isOn ~= nil and isOn(ToastRules.RIGHT_FLAG)
	if icon ~= nil and isPortrait(icon) then
		return { kind = "portrait", name = icon }
	end
	if icon ~= nil and string.sub(icon, 1, 9) == "ShopBuild" then
		return { kind = "icon", name = icon } -- (decorRoll, issue 4508) a decor piece shows itself, not "yours" as a gift
	end
	if icon == "ShopCoins2x" then
		return { kind = "icon", name = icon :: string } -- (issue 4931) claimed 2x time shows the 2x, not a plain coin
	end
	local lower = string.lower(text)
	local function has(words: string): boolean
		return string.find(lower, words, 1, true) ~= nil
	end
	if icon ~= nil and has(" yours!") and CosmeticCrateRules.isLookIcon(icon) then
		return { kind = "icon", name = icon } -- (cosmeticCrates, issue 4743) a won look shows itself, not a gift
	end
	-- a crate first: "Ginger left you a crate!" gives the crate, not the cat
	if has("crate") then
		if right then
			if icon ~= nil and string.sub(icon, 1, 5) == "Crate" then
				return { kind = "icon", name = icon }
			end
			local named = ToastRules.crateKind(text)
			return {
				kind = "icon",
				name = if named == CosmeticCrateRules.KIND
					then CosmeticCrateRules.ICON
					else CrateRules.icon(named, isOn),
			}
		end
		return { kind = "icon", name = "Crate" }
	end
	local got = string.match(text, "^You got (%w+)!")
	if got and isPortrait(got) then
		return { kind = "portrait", name = got }
	end
	-- any cat or pet named as the notice's first word ("Clover is star 2", "Mochi moved into your window") or
	-- anywhere after "washed " or before " is yours"
	for _, name in
		{
			string.match(text, "^(%w+)") or "",
			string.match(text, "washed (%w+)") or "",
			string.match(text, "(%w+) is yours") or "",
			string.match(text, "get (%w+)$") or "",
			string.match(text, "Index: (%w+)") or "",
		}
	do
		if name ~= "" and isPortrait(name) then
			return { kind = "portrait", name = name }
		end
	end
	-- (spaSupplies, issue 1615) a spa supply named on top of a reward ("+2 Bubble Shampoo") shows that supply's
	-- picture, so a child who cannot read sees what they got; a crate or a cat or pet above still comes first
	for _, item in SupplyRules.ITEMS do
		local info = SupplyRules.INFO[item]
		if info and has(string.lower(info.name)) then
			return { kind = "icon", name = SupplyViewRules.PICTURES[item] }
		end
	end
	if string.match(text, "^Day %d+:") or has("gift") then
		return { kind = "icon", name = "Gift" }
	end
	if has(" bow ") then
		return { kind = "icon", name = "Bow" }
	end
	if has("cat index") then
		return { kind = "icon", name = "Index" }
	end
	if has("works here") or has("helper") then
		return { kind = "icon", name = "Helper" }
	end
	if has("special visitor") then
		return { kind = "icon", name = "Star" }
	end
	if has("is ready") or has("building the") then
		return { kind = "icon", name = "Build" }
	end
	if has("coins") then
		return { kind = "icon", name = "Coins" }
	end
	if has("is yours") then
		return { kind = "icon", name = "Gift" }
	end
	if right and icon ~= nil and icon ~= "" then
		return { kind = "icon", name = icon }
	end
	return nil
end

export type Pop = { title: string, sub: string }

-- The big popup's words for a notice that is a reward worth stopping for (issue 1024), or nil for one that stays a
-- small card: a pet, a crate, a gift, a check-in day, something bought or a fuse. Coins, builds and news stay small,
-- they come often. The title is the first sentence, the rest goes under it. `isOn` reads the switches (crateOneLine).
function ToastRules.popOf(
	text: string,
	kind: ("info" | "warning")?,
	isOn: ((flag: string) -> boolean)?
): Pop?
	if kind == "warning" then
		return nil
	end
	local lower = string.lower(text)
	local big = string.match(text, "^You got %w+!") ~= nil
		or string.find(lower, "crate", 1, true) ~= nil
		or string.find(lower, "is yours", 1, true) ~= nil
		or string.find(lower, "are yours", 1, true) ~= nil
		or string.match(text, "^Day %d+:") ~= nil
		or string.match(text, "^%w+ is star %d+$") ~= nil
		or string.find(lower, "cat index complete", 1, true) ~= nil
	if not big or string.find(lower, "no crate", 1, true) ~= nil then
		return nil
	end
	local title, rest = string.match(text, "^(.-[!%.])%s+(.+)$")
	if title == nil or rest == nil then
		title, rest = string.match(text, "^(Day %d+:)%s*(.+)$")
	end
	if title ~= nil and rest ~= nil then
		local line: string = rest
		-- the popup closes on any tap, so it never says "tap it": it says where the crate is (Review-QA on #1026)
		if string.match(line, "^Tap ") and string.find(lower, "crate", 1, true) ~= nil then
			line = if not ToastRules.crateInPets(isOn)
				then "It's waiting on your spa floor"
				elseif string.match(text, "^%d") then "Open them in Pets"
				else "Open it in Pets"
		end
		return { title = title, sub = line }
	end
	return { title = text, sub = "" }
end

-- (rareShout, issue 2057) How long a notice shows and how soon it gives way to a waiting one: `seconds` and `short` as
-- given, except a Legendary banner, which shows its full RareShoutRules.SHOW_SECONDS.
function ToastRules.times(text: string, seconds: number, short: number): (number, number)
	if RareShoutRules.isShout(text) then
		return RareShoutRules.SHOW_SECONDS, RareShoutRules.SHOW_SECONDS
	end
	return seconds, short
end

return table.freeze(ToastRules)
