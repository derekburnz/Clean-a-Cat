--!strict
-- Switch bonusPics (issue 1587, Derek 2026-12-03: "show bonuses with little images beside them, remember little kids
-- will play everything should be possible to be understood with images"): every bonus line on a pet gets a small
-- picture in front of it, so the picture alone says which bonus it is. The words stay beside it for readers.
--
--   BonusPicRules.FLAG          the switch
--   BonusPicRules.of(text)      the icon name (UI/HUD/Icons) for a bonus line's words, or nil when it names no bonus

local BonusPicRules = {}

BonusPicRules.FLAG = "bonusPics"

-- Checked in this order, so "+10% faster helpers" is the helper picture, not the wash, and "+30% helper coins" is the
-- helper too (what a helper gets), while "+20% tip money" is the coin.
local WORDS: { { word: string, icon: string } } = {
	{ word = "helper", icon = "Helper" }, -- faster helpers, a helper's pay or coins
	{ word = "rare", icon = "Sparkle" }, -- rare cats come more often
	{ word = "patience", icon = "Heart" }, -- customers wait longer
	{ word = "wash", icon = "ShopGoldenSponge" }, -- faster wash
	{ word = "bell", icon = "WinterBell" }, -- (snowCrate, issue 2674) a Snow pet's more bells in a winter event
	{ word = "tip", icon = "Coins" }, -- tips and tip money
	{ word = "pay", icon = "Coins" }, -- pay
	{ word = "boost", icon = "Coins" }, -- the old "+5% boost" words, which are tips
}

function BonusPicRules.of(text: string): string?
	local lower = string.lower(text)
	for _, entry in WORDS do
		if string.find(lower, entry.word, 1, true) then
			return entry.icon
		end
	end
	return nil
end

return table.freeze(BonusPicRules)
