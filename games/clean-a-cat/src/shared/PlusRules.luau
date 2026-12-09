--!strict
-- PlusRules: the Roblox Plus perks card (issue 2531, switch plusPerks, off by default). Derek, 2026-12-09: "this game I
-- tried has this small plus symbol and when clicked shows benefits for plus like this make this a thing mine aswell if
-- its just one small symbol in the corner".
--
-- A small round "+" in the top bar (HUD/SideButtons) opens a card (UI/PlusCard) listing what Roblox Plus members get
-- here, each perk with its picture, and a "Get Roblox Plus" button that asks the server to open Roblox's own Plus
-- prompt (MarketplaceService:PromptRobloxSubscriptionPurchase). Research issue 2528: Roblox pays the game 250 Robux a
-- month for up to 3 months when a player subscribes through this prompt; the perks themselves earn nothing.
--
-- Kept modest and fair for a young audience (monetization-policy): a member gets a little more, never something a
-- free player cannot reach, and nothing random. The card opens only from the button, never by itself, and says
-- nothing that hurries or nags. The server decides who is a member from Player.HasRobloxSubscription (PlusService)
-- and sets PlusRules.ATTRIBUTE, which the card, the recap line and the chat tag read.
--
-- The perks:
--   coins  +COIN_SHARE of every hand wash's pay (SpaService), its own recap line; never a helper's pay
--   tag    a gold + before the member's name in chat (ThankYouController), drawn on each device
-- Pure, so tests/specs/PlusRules.spec.luau covers it.
local PlusRules = {}

PlusRules.FLAG = "plusPerks"
PlusRules.WINDOW = "Plus" -- the card's name for UI.open and the HUD button
PlusRules.ATTRIBUTE = "PlusMember" -- Player: true while the server sees Roblox Plus and the switch is on
PlusRules.REMOTE = "RequestPlusPrompt" -- client to server, no arguments
PlusRules.REQUEST_PER_SECOND = 0.5 -- one each 2 seconds
PlusRules.PROMPT_SECONDS = 10 -- the least gap between two prompts for one player

PlusRules.COIN_SHARE = 0.1 -- +10% of a hand wash's pay

PlusRules.GOLD = "F5C542"
PlusRules.MARK = "+" -- the chat tag's glyph, drawn gold: no upload needed
PlusRules.CHAT_TAG = `<font color="#{PlusRules.GOLD}"><b>{PlusRules.MARK}</b></font> `

-- The card's words, short: the pictures carry the meaning.
PlusRules.TITLE = "Roblox Plus"
PlusRules.LEAD = "Plus members get:"
PlusRules.GET = "Get Roblox Plus"
PlusRules.HAVE = "You have Plus!"
PlusRules.RECAP_LINE = "Roblox Plus"

export type Perk = { key: string, icon: string, big: string, say: string }

-- In the card's order. `icon` is a HUD/Icons name; `big` is the short bold part, `say` the rest.
PlusRules.PERKS = table.freeze({
	table.freeze({ key = "coins", icon = "Coins", big = "+10%", say = "coins every wash" }) :: Perk,
	table.freeze({ key = "tag", icon = "PlusMark", big = "Gold +", say = "by your name in chat" }) :: Perk,
}) :: { Perk }

-- The extra coins a member gets on a hand wash that paid `coins`: 0 for a non-member, with the switch off, or for a
-- pay that is not a positive number.
function PlusRules.coinExtra(coins: number, member: boolean, on: boolean): number
	if not member or not on or coins ~= coins or coins <= 0 or coins == math.huge then
		return 0
	end
	return math.floor(coins * PlusRules.COIN_SHARE + 0.5)
end

-- Whether the server may open the Plus prompt now: switch on, not a member already, and PROMPT_SECONDS since this
-- player's last prompt (`last` nil for none). `now` and `last` are os.clock() values.
function PlusRules.mayPrompt(on: boolean, member: boolean, last: number?, now: number): boolean
	if not on or member then
		return false
	end
	return last == nil or now - last >= PlusRules.PROMPT_SECONDS
end

-- The chat prefix for a message: the gold + before the name for a member, the name as it was otherwise.
function PlusRules.prefix(prefix: string, member: boolean): string
	return if member then PlusRules.CHAT_TAG .. prefix else prefix
end

return table.freeze(PlusRules)
