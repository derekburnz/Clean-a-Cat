--!strict
-- WashTidyRules (switch washTidy, issue 3893): the wash screen's small faults from the Studio bug run of 2026-12-22.
--   * The first Dry of a session showed an empty picture in the step list and on the wash bar. Every icon is fetched at
--     join, but Roblox still takes a moment to turn a fetched picture into one it can draw, and only the opening's
--     pictures were kept drawn. The wash's own (PICTURES) are now kept drawn too (UI/Preload).
--   * The dry took the next step's row on the list ("Dry!" in place of "Bow!"). It has a row of its own above it now.
--   * The bow on the side table was tiny and pale: a yellow glow at half strength over a light bow, on a white stand.
--     It is bigger, the glow is a light one, and the stands are a berry brown that every bow colour stands out from.
--   * Give up stood over the tub on a small phone. It was kept right of the thumbstick, but walking is paused in the
--     wash's close-up view, so there it has the bottom left corner itself (Derek, 2026-12-16: "bottom left corner").
--   * A finished quest's line ("Quest done: Wash 3 cats! +60 coins") showed under the recap card and was gone before
--     the card closed. It waits for the card to close.
-- Pure, so tests/specs/WashTidyRules.spec.luau covers it; the parts named above read it.
local WashTidyRules = {}

WashTidyRules.FLAG = "washTidy"

-- Every picture the step list and the wash bar's badge can show, by Icons name (HUD.STEPS, WashDraft.bathIcon,
-- KidWordsRules.DRY_ICON and WashMeter.LOOKS). The UI gate's WashTidy scene fails when a wash draws one that is not here.
WashTidyRules.PICTURES = table.freeze({
	"ShopBuildDryer",
	"Sponge",
	"Brush",
	"Smell",
	"SupplySoap",
	"SupplyShampoo",
	"Claws",
	"Bow",
	"Perfume",
	"Camera",
	"Mud",
	"Tangles",
	"Wet",
}) :: { string }

-- The ids of PICTURES, each once, empty ones left out.
function WashTidyRules.pictureIds(icons: { [string]: string }): { string }
	local ids: { string } = {}
	for _, name in WashTidyRules.PICTURES do
		local id = icons[name]
		if id and id ~= "" and not table.find(ids, id) then
			table.insert(ids, id)
		end
	end
	return ids
end

WashTidyRules.GLOW = 0.35 -- added to bowShow's fill transparency: the bow's own colour shows through the glow

WashTidyRules.BOW_WIDE = 1.5 -- studs across a bow on the table when there is room beside it
WashTidyRules.BOW_MOST = 1.8 -- the most a small bow grows

-- The scale of a bow `width` studs across on its stand when `count` are shown: every tier about BOW_WIDE across. With
-- three side by side (stands 1.25 studs apart) it stays 1, as before: a Royal bow is 1.15 across already.
function WashTidyRules.bowScale(count: number, width: number): number
	if count >= 3 or width ~= width or width <= 0 then
		return 1
	end
	return math.clamp(WashTidyRules.BOW_WIDE / width, 1, WashTidyRules.BOW_MOST)
end

-- The glow over the bow to grab: bowShow's own `fill` transparency made lighter, never past clear.
function WashTidyRules.glow(fill: number): number
	return math.min(1, fill + WashTidyRules.GLOW)
end

WashTidyRules.STAND = Color3.fromHex("8A4A5A") -- warm berry brown, a shade lighter than the menus' ink

-- Whether a piece of the bow table belongs to a stand: `from` is its middle seen from the nearest BowSpot, in studs
-- (CleanACat_Prop_BowTable: the stands' pieces are 0.44 to 0.65 under their spot, the table's top 0.78 under it).
function WashTidyRules.isStand(from: Vector3): boolean
	return math.abs(from.X) < 0.4 and math.abs(from.Z) < 0.4 and from.Y < -0.3 and from.Y > -0.7
end

-- Whether a notice says a quest is done (QuestRules.noticeText).
function WashTidyRules.isQuest(text: string): boolean
	return string.match(text, "^Quest done: ") ~= nil
		or string.match(text, "^%d+ quests done! ") ~= nil
end

-- Whether a notice waits now: a quest's line while the recap card covers the middle of the screen.
function WashTidyRules.noticeWaits(text: string, recapCard: boolean, on: boolean): boolean
	return on and recapCard and WashTidyRules.isQuest(text)
end

return table.freeze(WashTidyRules)
