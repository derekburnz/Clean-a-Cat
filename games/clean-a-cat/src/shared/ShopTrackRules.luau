--!strict
-- ShopTrackRules (switch shopTrack, issue 4610; Derek, 2026-12-25: "see when people open up store, which tabs they view
-- ... did they view all of them? Did they view just the codes? ... which ones did they click on if they clicked on any
-- passes after?"). Custom events, not a funnel: all ten of Roblox's daily funnels are used, and tabs have no order.
--
--   shop_visit  once a visit. Value: the seconds the Shop itself was open. Fields: 1 the tabs seen ("Only Featured",
--               "All tabs" or "Featured-Codes"), 2 the first item whose price was tapped (else the first item looked
--               into, else "none"), 3 the tab it was tapped from ("none")
--   shop_tab    each tab seen, once a visit. Fields: 1 the tab, 2 "opened_on" (the Shop opened there) or "went_to"
--   shop_tap    each item tapped, once a visit for each way. Fields: 1 the item, 2 the tab, 3 how (HOWS)
--
-- A visit starts when the Shop shows and ends when no window is left open, so a crate or the CatPass opened from the
-- Shop and back is one visit. Every field is a fixed short word, never a name or id; the device is Creator Hub's own
-- platform filter. ShopTrackController reports, ShopTrackService checks each word here and sends.
--
-- (switch shopFunnelV2, issue 4711) The funnel shop_v2, in shop_v1's place, from the same reports (Util/ShopFunnel):
-- one run a Shop visit, field 1 the device. A prompt or a buy counts only when it was asked for from the Shop, or from a
-- window the Shop opened (FROM_SHOP), in the visit that is open; shop_v1 also counted every later prompt in the game.
-- Only steps every buyer passes: Roblox counts a skipped step as done, so tabs and info cards stay in shop_tab and
-- shop_tap. The same switch gives purchase_step a third field, PLACES: where that prompt was asked for.
-- Pure, so tests/specs/ShopTrackRules.spec.luau covers it.
local AllPassesRules = require(script.Parent:WaitForChild("AllPassesRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local ShopViewRules = require(script.Parent:WaitForChild("ShopViewRules"))
local StarterViewRules = require(script.Parent:WaitForChild("StarterViewRules"))
local StoreTabRules = require(script.Parent:WaitForChild("StoreTabRules"))

local ShopTrackRules = {}

ShopTrackRules.FLAG = "shopTrack"
ShopTrackRules.REMOTE = "ReportShop"
ShopTrackRules.VISIT = "shop_visit"
ShopTrackRules.TAB = "shop_tab"
ShopTrackRules.TAP = "shop_tap"
ShopTrackRules.NONE = "none"
ShopTrackRules.VISITS_MAX = 60 -- visits one player can log a session, so a made up flood stays small
ShopTrackRules.DONE_WAIT = 0.5 -- seconds with no window open before a visit ends (going back to the Shop takes a frame)

ShopTrackRules.FUNNEL_FLAG = "shopFunnelV2"
ShopTrackRules.FUNNEL = "shop_v2"
ShopTrackRules.STEPS = table.freeze({
	"shop_opened", -- 1 the Shop shows
	"item_tapped", -- 2 a card's price, its own window or its "i" tapped
	"prompt_shown", -- 3 Roblox's purchase prompt opened for something asked for in this visit
	"bought", -- 4 that prompt went through, also when the Shop was closed meanwhile
}) :: { string }
-- The windows a prompt still counts for the Shop in: the Shop and those its cards open.
ShopTrackRules.FROM_SHOP = table.freeze({
	ShopViewRules.WINDOW,
	StarterViewRules.WINDOW,
	"CatPass",
	"Crate",
}) :: { string }
ShopTrackRules.PLACES = table.freeze({ shop = "shop", other = "other" })

-- What the client reports: "tab" (id), "tap" (item, how), "hidden" (the Shop closed), "away" (a window that is not the
-- Shop's opened over the visit), "done" (no window is open).
ShopTrackRules.WHATS = table.freeze({ "tab", "tap", "hidden", "away", "done" }) :: { string }
-- buy: the price that asks for Roblox's prompt; open: a card that opens its own window; info: the "i".
ShopTrackRules.HOWS = table.freeze({ "buy", "open", "info" }) :: { string }

local tabs: { string } = {}
for _, tab in StoreTabRules.TABS do
	table.insert(tabs, tab.id)
end
ShopTrackRules.TABS = table.freeze(tabs) :: { string }

-- Every card key the Shop can show (StoreTabRules.Entry.key).
local items: { string } = { AllPassesRules.KEY, "StarterPack", "CatPass", StoreTabRules.THANK_YOU }
for _, list in { Passes.KEYS, LooksPackRules.KEYS, CrateRules.SHOP_KEYS } do
	for _, key in list do
		table.insert(items, key)
	end
end
ShopTrackRules.ITEMS = table.freeze(items) :: { string }

-- How a tapped card counts, by the kind ShopWindow tells its listeners (`buyKind` is StarterViewRules.BUY_KIND).
function ShopTrackRules.howOf(kind: string, buyKind: string): string
	return if kind == "crate"
			or kind == "starter"
			or kind == "catpass"
		then "open"
		elseif kind == buyKind or kind == "pack" or kind == "thankyou" then "buy"
		else "info"
end

export type Tap = { item: string, tab: string, how: string }
export type Visit = {
	seen: { [string]: boolean },
	tab: string, -- the tab showing
	taps: { Tap },
	openAt: number?, -- the clock when the Shop last showed; nil while it is hidden
	seconds: number, -- how long it was open before that
}

function ShopTrackRules.start(tab: string, now: number): Visit
	return { seen = {}, tab = tab, taps = {}, openAt = now, seconds = 0 }
end

-- The Shop shows `tab`. True the first time this visit.
function ShopTrackRules.see(visit: Visit, tab: string, now: number): boolean
	visit.tab = tab
	if visit.openAt == nil then
		visit.openAt = now
	end
	if visit.seen[tab] then
		return false
	end
	visit.seen[tab] = true
	return true
end

-- `item` was tapped on the tab showing. The tap the first time this visit it was tapped that way, else nil.
function ShopTrackRules.tap(visit: Visit, item: string, how: string): Tap?
	for _, old in visit.taps do
		if old.item == item and old.how == how then
			return nil
		end
	end
	local tap: Tap = { item = item, tab = visit.tab, how = how }
	table.insert(visit.taps, tap)
	return tap
end

function ShopTrackRules.hide(visit: Visit, now: number)
	local openAt = visit.openAt
	if openAt ~= nil then
		visit.seconds += math.max(0, now - openAt)
		visit.openAt = nil
	end
end

-- The tabs seen in one word: in the Shop's order, "All tabs" when every one in `shown` was seen.
function ShopTrackRules.tabsWord(seen: { [string]: boolean }, shown: { string }): string
	local out: { string } = {}
	for _, tab in ShopTrackRules.TABS do
		if seen[tab] then
			table.insert(out, tab)
		end
	end
	if #out == 1 then
		return `Only {out[1]}`
	end
	for _, tab in shown do
		if not seen[tab] then
			return table.concat(out, "-")
		end
	end
	return "All tabs"
end

-- shop_visit's three fields.
function ShopTrackRules.fields(visit: Visit, shown: { string }): { string }
	local pick: Tap? = visit.taps[1]
	for _, tap in visit.taps do
		if tap.how == "buy" then
			pick = tap
			break
		end
	end
	return {
		ShopTrackRules.tabsWord(visit.seen, shown),
		if pick then pick.item else ShopTrackRules.NONE,
		if pick then pick.tab else ShopTrackRules.NONE,
	}
end

return table.freeze(ShopTrackRules)
